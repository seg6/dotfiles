# The shell and the tools typed into it. config.fish is read as it is; the
# plugins are pinned here. Each system adds where copied text goes.
{ config, ... }:
let
  inherit (config.flake.modules) homeManager;
  common = ../../dotfiles/common;
in
{
  flake.modules.homeManager.shell =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # Every file of fish/functions and fish/completions, linked one by one.
      fish =
        dir:
        map (name: {
          name = "fish/${dir}/${name}";
          value.source = common + "/fish/${dir}/${name}";
        }) (builtins.attrNames (builtins.readDir (common + "/fish/${dir}")));
    in
    {
      home.sessionPath = [ "$HOME/.local/bin" ];

      # Called by path from elsewhere in this file and from tmux.conf; the rest of
      # what is typed is in nix/packages/common.txt.
      home.packages = with pkgs; [
        felix-cli
        ws
      ];

      programs.fish = {
        enable = true;
        shellInit = builtins.readFile (common + "/fish/config.fish");
        # nvm.fish activates $nvm_default_version in every new shell. A universal
        # variable, set once, lets each machine change it.
        interactiveShellInit = ''
          set -q nvm_default_version; or set -U nvm_default_version 26

          # The worn scheme's colours, now and whenever `scheme` changes it.
          function __scheme_colours --on-variable dotfiles_scheme
              set -l file ${config.xdg.configHome}/dotfiles/current/fish
              test -r $file; and source $file
          end
          __scheme_colours
        '';
        plugins = [
          {
            name = "done";
            src = pkgs.fishPlugins.done.src;
          }
          {
            name = "sponge";
            src = pkgs.fishPlugins.sponge.src;
          }
          {
            name = "fzf-fish";
            src = pkgs.fishPlugins.fzf-fish.src;
          }
          {
            name = "nvm";
            src = pkgs.fetchFromGitHub {
              owner = "jorgebucaran";
              repo = "nvm.fish";
              rev = "2.2.17";
              hash = "sha256-BNnoP9gLQuZQt/0SOOsZaYOexNN2K7PKWT/paS0BJJY=";
            };
          }
        ];
      };

      xdg.configFile = {
        "tmux/tmux.conf".source = common + "/tmux/tmux.conf";
        "ws/config.toml".source = common + "/ws/config.toml";

        # tmux.conf and ws read their colours from these.
        "tmux/theme.conf".source = config.lib.scheme.current "tmux.conf";
        "ws/theme.toml".source = config.lib.scheme.current "ws.toml";
      }
      // lib.listToAttrs (fish "functions" ++ fish "completions");

      scheme.files = {
        "tmux.conf" =
          { colors, tints, ... }:
          let
            on = hue: "fg=${tints.${hue}.ink},bg=${tints.${hue}.wash}";
            # A tinted scheme marks as a pen would, a cell of room each side;
            # the others underline and turn over, as they always have.
            marks =
              if tints == null then
                {
                  pad = "";
                  here_style = "fg=${colors.fg},bg=default,underscore";
                  session_style = "fg=${colors.fg},bg=default";
                  prefix_style = "fg=${colors.red},bg=default";
                  message_style = "fg=${colors.bg},bg=${colors.fg}";
                  mode_style = "fg=${colors.bg},bg=${colors.fg}";
                }
              else
                {
                  pad = " ";
                  here_style = on "purple";
                  session_style = on "teal";
                  prefix_style = on "orange";
                  message_style = on "blue";
                  mode_style = on "orange";
                };
          in
          lib.concatMapStrings (name: "set -g @${name} \"${colors.${name}}\"\n") [
            "bg"
            "fg"
            "dim"
            "red"
            "surface"
            "surface_alt"
          ]
          + lib.concatStrings (lib.mapAttrsToList (name: value: "set -g @${name} \"${value}\"\n") marks);
        "ws.toml" =
          { colors, tints, ... }:
          (pkgs.formats.toml { }).generate "ws-theme.toml" {
            ui.colors = {
              foreground = colors.fg;
              accent = colors.accent;
              muted = colors.dim;
              session = colors.green;
              branch = colors.cyan;
              warning = colors.yellow;
              error = colors.red;
              selected_foreground = colors.bg;
            }
            # The row chosen, marked.
            // lib.optionalAttrs (tints != null) {
              selected_foreground = tints.purple.ink;
              selected_background = tints.purple.wash;
            };
          };
        # The command line's colours. A scheme with tints marks it as Helix
        # marks code; the others keep fish's own. `scheme` sets
        # dotfiles_scheme, and every fish reads this again when it changes.
        "fish" =
          { colors, tints, ... }:
          let
            # Fish would read "#" as the start of a comment; set_color takes
            # the hex bare.
            bare = lib.removePrefix "#";
            # The prompt's parts that a tinted scheme marks.
            parts = [
              "status"
              "ssh"
              "dir"
              "branch"
              "mode_insert"
              "mode_normal"
            ];
          in
          if tints == null then
            ''
              fish_config theme choose default
              set -e -g ${lib.concatMapStringsSep " " (part: "fish_prompt_mark_${part}") parts}
            ''
          else
            let
              on = hue: "${bare tints.${hue}.ink} --background=${bare tints.${hue}.wash}";
              set = prefix: lib.mapAttrsToList (name: value: "set -g ${prefix}${name} ${value}\n");
            in
            lib.concatStrings (
              set "fish_" {
                color_normal = bare colors.fg;
                color_command = "${bare colors.fg} --bold";
                color_keyword = on "purple";
                color_quote = on "green";
                color_param = bare colors.fg;
                color_option = on "blue";
                color_redirection = bare colors.dim;
                color_end = bare colors.dim;
                color_operator = bare colors.dim;
                color_escape = on "orange";
                color_comment = "${bare colors.dim} --background=${bare colors.surface}";
                color_error = bare colors.red;
                color_autosuggestion = bare colors.dim;
                color_valid_path = "--underline";
                color_search_match = "--background=${bare tints.orange.wash}";
                color_selection = "--background=${bare tints.orange.wash}";
                color_cancel = bare colors.dim;
                pager_color_prefix = "${bare colors.fg} --bold";
                pager_color_completion = bare colors.fg;
                pager_color_description = bare colors.dim;
                pager_color_progress = bare colors.dim;
                pager_color_selected_background = "--background=${bare tints.purple.wash}";
              }
              ++ set "fish_prompt_mark_" {
                status = "${bare colors.red} --background=${bare tints.orange.wash}";
                ssh = on "blue";
                dir = on "teal";
                branch = on "green";
                mode_insert = on "purple";
                mode_normal = on "orange";
              }
            );
        # fzf reads this each time it starts. Its own colours are for a dark
        # terminal; these follow the scheme.
        "fzf" =
          {
            mode,
            colors,
            tints,
            ...
          }:
          let
            # On a tinted scheme the match is only bolder, and the line chosen sits on a wash.
            hl = if tints == null then colors.red else "${colors.fg}:bold:underline";
            chosen = if tints == null then colors.surface else tints.purple.wash;
          in
          lib.concatStringsSep "," [
            "--color=${mode}"
            "fg:-1"
            "bg:-1"
            "hl:${hl}"
            "fg+:${colors.fg}"
            "bg+:${chosen}"
            "hl+:${hl}"
            "info:${colors.dim}"
            "border:${colors.surface_alt}"
            "prompt:${colors.fg}"
            "pointer:${colors.fg}"
            "marker:${colors.red}"
            "spinner:${colors.dim}"
            "header:${colors.dim}"
          ]
          + "\n";
      };
      home.sessionVariables.FZF_DEFAULT_OPTS_FILE = "${config.xdg.configHome}/dotfiles/current/fzf";

      home.file.".local/bin/file-manager".source = lib.getExe' pkgs.felix-cli "felix";
      # tmux.conf calls ws by this path, since run-shell may not have the profile on PATH.
      home.file.".local/bin/ws".source = lib.getExe pkgs.ws;
    };

  flake.modules.nixos.shell =
    { pkgs, ... }:
    {
      hm = {
        imports = [ homeManager.shell ];
        xdg.configFile."tmux/platform.conf".text = ''
          set -s copy-command "${pkgs.wl-clipboard}/bin/wl-copy"
        '';
      };
    };

  # Homebrew on the PATH, too.
  flake.modules.darwin.shell =
    { lib, ... }:
    {
      hm = {
        imports = [ homeManager.shell ];
        programs.fish.shellInit = lib.mkBefore ''
          if test -x /opt/homebrew/bin/brew
              /opt/homebrew/bin/brew shellenv | source
          end
        '';
        xdg.configFile."tmux/platform.conf".text = ''
          set -s copy-command "pbcopy"
        '';
      };
    };
}

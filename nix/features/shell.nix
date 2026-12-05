# The shell and the tools typed into it. config.fish is read as it is; the
# plugins are pinned here. Each system adds where copied text goes.
{ config, ... }:
let
  inherit (config.palette) colors;
  inherit (config.flake.modules) homeManager;
  common = ../../dotfiles/common;
in
{
  flake.modules.homeManager.shell =
    { lib, pkgs, ... }:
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
        interactiveShellInit = "set -q nvm_default_version; or set -U nvm_default_version 26";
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
        "tmux/theme.conf".text = lib.concatMapStrings (name: "set -g @${name} \"${colors.${name}}\"\n") [
          "bg"
          "fg"
          "dim"
          "red"
          "surface"
          "surface_alt"
        ];
        "ws/theme.toml".source = (pkgs.formats.toml { }).generate "ws-theme.toml" {
          ui.colors = {
            foreground = colors.fg;
            accent = colors.accent;
            muted = colors.dim;
            session = colors.green;
            branch = colors.cyan;
            warning = colors.yellow;
            error = colors.red;
            selected_foreground = colors.bg;
          };
        };
      }
      // lib.listToAttrs (fish "functions" ++ fish "completions");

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

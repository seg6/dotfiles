# The shell and the tools typed into it.
{
  lib,
  pkgs,
  dotfiles,
  ...
}:
let
  inherit (import ../palette.nix) colors;
  common = dotfiles + "/common";
  functions = builtins.attrNames (builtins.readDir (common + "/fish/functions"));
in
{
  home.sessionPath = [ "$HOME/.local/bin" ];

  home.packages = with pkgs; [
    bat
    btop
    direnv
    duf
    dust
    eza
    fastfetch
    fd
    felix-cli
    fx
    fzf
    go
    gopls
    hyperfine
    imagemagick
    jq
    just
    lazygit
    less
    marksman
    ncdu
    nmap
    opencode
    p7zip
    ripgrep
    rsync
    rustup
    shellcheck
    tmux
    tokei
    tree
    unzip
    wget
    yq-go
    zoxide
    ws
    claude-code
  ];

  # config.fish is read as it is; the plugins are pinned here.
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
  // lib.listToAttrs (
    map (name: {
      name = "fish/functions/${name}";
      value.source = common + "/fish/functions/${name}";
    }) functions
  );

  home.file.".local/bin/file-manager".source = lib.getExe' pkgs.felix-cli "felix";
  # tmux.conf calls ws by this path, since run-shell may not have the profile on PATH.
  home.file.".local/bin/ws".source = lib.getExe pkgs.ws;
}

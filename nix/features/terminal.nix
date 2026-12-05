# Kitty: its configuration from dotfiles/, its colours from the scheme being
# worn. On Linux it comes from nixpkgs; on the Mac from Homebrew, as an app with
# a window.
{ config, ... }:
let
  inherit (config.flake.modules) homeManager;
  dotfiles = ../../dotfiles;
in
{
  flake.modules.homeManager.terminal =
    { config, lib, ... }:
    {
      xdg.configFile = {
        "kitty/kitty.conf".source = dotfiles + "/common/kitty/kitty.conf";
        "kitty/fonts.conf".source = dotfiles + "/common/kitty/fonts.conf";
        "kitty/current-theme.conf".source = config.lib.scheme.current "kitty.conf";
      };

      scheme.files."kitty.conf" =
        {
          colors,
          ansi,
          tints,
          ...
        }:
        let
          # What is selected is gone over with the orange marker; the tab in
          # use with the purple.
          marked = lib.optionalString (tints != null) ''

            selection_background ${tints.orange.wash}
            selection_foreground ${tints.orange.ink}
            url_color ${tints.blue.ink}
            active_tab_foreground ${tints.purple.ink}
            active_tab_background ${tints.purple.wash}
          '';
        in
        ''
          background ${colors.bg}
          foreground ${colors.fg}
          cursor ${ansi.cursor}
          selection_background ${ansi.selection}
          selection_foreground ${colors.fg}

          color0 ${ansi.black}
          color1 ${ansi.red}
          color2 ${ansi.green}
          color3 ${ansi.yellow}
          color4 ${ansi.blue}
          color5 ${ansi.magenta}
          color6 ${ansi.cyan}
          color7 ${ansi.white}
          color8 ${ansi.bright_black}
          color9 ${ansi.bright_red}
          color10 ${ansi.bright_green}
          color11 ${ansi.bright_yellow}
          color12 ${ansi.bright_blue}
          color13 ${ansi.bright_magenta}
          color14 ${ansi.bright_cyan}
          color15 ${ansi.bright_white}

          active_tab_foreground ${colors.fg}
          active_tab_background ${colors.bg}
          inactive_tab_foreground ${colors.dim}
          inactive_tab_background ${colors.bg}
        ''
        + marked;
    };

  flake.modules.nixos.terminal =
    { pkgs, ... }:
    {
      hm = {
        imports = [ homeManager.terminal ];
        home.packages = [ pkgs.kitty ];
        xdg.configFile."kitty/desktop.conf".source = dotfiles + "/linux/kitty/desktop.conf";
      };
    };

  flake.modules.darwin.terminal = {
    homebrew.casks = [ "kitty" ];
    hm = {
      imports = [ homeManager.terminal ];
      xdg.configFile = {
        "kitty/desktop.conf".source = dotfiles + "/macos/kitty/desktop.conf";
        "kitty/display.py".source = dotfiles + "/macos/kitty/display.py";
      };
    };
  };
}

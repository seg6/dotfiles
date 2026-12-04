# Kitty: its configuration from dotfiles/, its colours from the palette. The
# program itself, and desktop.conf, come from each system's own desktop file.
{ dotfiles, ... }:
let
  inherit (import ../palette.nix) colors ansi;
in
{
  xdg.configFile = {
    "kitty/kitty.conf".source = dotfiles + "/common/kitty/kitty.conf";
    "kitty/fonts.conf".source = dotfiles + "/common/kitty/fonts.conf";
    "kitty/current-theme.conf".text = ''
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
    '';
  };
}

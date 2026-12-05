# The shell's Linux half: where copied text goes.
{ pkgs, ... }:
{
  xdg.configFile."tmux/platform.conf".text = ''
    set -s copy-command "${pkgs.wl-clipboard}/bin/wl-copy"
  '';
}

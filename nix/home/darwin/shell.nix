# The shell's Mac half: Homebrew on the PATH, and where copied text goes.
{ lib, pkgs, ... }:
{
  # Only what the Mac needs and Linux does not; `just add <name> mac`.
  home.packages = with pkgs; [ ];

  programs.fish.shellInit = lib.mkBefore ''
    if test -x /opt/homebrew/bin/brew
        /opt/homebrew/bin/brew shellenv | source
    end
  '';

  xdg.configFile."tmux/platform.conf".text = ''
    set -s copy-command "pbcopy"
  '';
}

# The shell's two faces, and the terminal's.
{ pkgs, ... }:
{
  fonts.packages = with pkgs; [
    folio-fonts
    fantasque-sans-mono
  ];
}

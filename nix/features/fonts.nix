# The faces: the shell's two first, then what applications and the terminal
# ask for. The Mac brings its own for everything else.
{
  flake.modules.nixos.fonts =
    { pkgs, ... }:
    {
      fonts.packages = with pkgs; [
        folio-fonts
        adwaita-fonts
        noto-fonts
        noto-fonts-cjk-sans
        noto-fonts-color-emoji
        font-awesome
        monaspace
        fantasque-sans-mono
        fira-code
        liberation_ttf
        nerd-fonts.jetbrains-mono
        nerd-fonts.meslo-lg
      ];
      fonts.fontconfig.defaultFonts = {
        sansSerif = [
          "Adwaita Sans"
          "Noto Sans"
        ];
        monospace = [
          "Fantasque Sans Mono"
          "Noto Sans Mono"
        ];
        emoji = [ "Noto Color Emoji" ];
      };
    };

  flake.modules.darwin.fonts =
    { pkgs, ... }:
    {
      fonts.packages = with pkgs; [
        folio-fonts
        fantasque-sans-mono
      ];
    };
}

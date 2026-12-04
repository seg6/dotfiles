# ilo. It updates itself, which nothing in the store can, so it is copied into
# /Applications once and left alone from then on.
{ pkgs, ... }:
let
  image = pkgs.fetchurl {
    url = "https://github.com/MartinPTielemans/woven/releases/download/ilo-v0.3.0/ilo-mac-arm64.dmg";
    hash = "sha256-ZM//5wfapeFxaZDw4FRyBIICfHabowveS0/Vcnw+j+A=";
  };
in
{
  system.activationScripts.postActivation.text = ''
    if [ ! -d /Applications/ilo.app ]; then
      volume=$(mktemp -d)
      /usr/bin/hdiutil attach -quiet -nobrowse -readonly -mountpoint "$volume" ${image}
      cp -R "$volume/ilo.app" /Applications/
      /usr/bin/hdiutil detach -quiet "$volume"
      rmdir "$volume"
      # Its updater replaces the app as the person using it.
      chown -R null:staff /Applications/ilo.app
    fi
  '';
}

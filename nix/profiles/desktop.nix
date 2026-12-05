# A NixOS machine with a screen: the Sway session, Folio, and what is used at a
# desk. A profile only gathers features.
{ config, ... }:
{
  flake.modules.nixos.desktop = {
    imports = with config.flake.modules.nixos; [
      sway
      folio
      theme
      terminal
      fonts
      audio
      onepassword
      browser
      apps
      containers
    ];
  };
}

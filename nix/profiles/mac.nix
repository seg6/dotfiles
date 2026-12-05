# A Mac: Rift, Folio, and what is used at a desk. A profile only gathers
# features.
{ config, ... }:
{
  flake.modules.darwin.mac = {
    imports = with config.flake.modules.darwin; [
      defaults
      rift
      folio
      terminal
      fonts
      onepassword
      browser
      apps
      spotify
    ];
  };
}

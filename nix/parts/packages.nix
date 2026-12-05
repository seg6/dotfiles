# What this repo builds itself, in pkgs/, added to nixpkgs under the same
# names; and the formatter.
{ config, inputs, ... }:
{
  imports = [ inputs.flake-parts.flakeModules.modules ];

  systems = [
    "x86_64-linux"
    "aarch64-darwin"
  ];

  flake.overlays.default = final: _prev: {
    ws = final.callPackage ../../pkgs/ws.nix { };
    felix-cli = final.callPackage ../../pkgs/felix-cli.nix { };
    folio-fonts = final.callPackage ../../pkgs/folio-fonts.nix { };
    folio-icons = final.callPackage ../../pkgs/folio-icons.nix { inherit (config.palette) colors; };
    quickshell-macos = final.callPackage ../../pkgs/quickshell-macos.nix {
      src = inputs.quickshell-macos;
    };
  };

  perSystem =
    { system, ... }:
    let
      pkgs = import inputs.nixpkgs {
        inherit system;
        overlays = [ config.flake.overlays.default ];
      };
    in
    {
      packages = {
        inherit (pkgs)
          ws
          felix-cli
          folio-fonts
          folio-icons
          ;
      };
      formatter = pkgs.nixfmt-tree;
    };
}

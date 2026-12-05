# How a machine becomes a system. Each file in nix/hosts defines one under
# `hosts.nixos` or `hosts.darwin`; it is given the base every machine of its
# kind has (features/base.nix) and the name it is defined under.
{
  lib,
  config,
  inputs,
  ...
}:
let
  inherit (config.flake.modules) nixos darwin;

  machines = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.deferredModule;
    default = { };
  };

  build =
    system: base:
    lib.mapAttrs (
      name: module:
      system {
        modules = [
          base
          module
          { networking.hostName = name; }
        ];
      }
    );
in
{
  options.hosts = {
    nixos = machines;
    darwin = machines;
  };

  config.flake = {
    nixosConfigurations = build inputs.nixpkgs.lib.nixosSystem nixos.base config.hosts.nixos;
    darwinConfigurations = build inputs.nix-darwin.lib.darwinSystem darwin.base config.hosts.darwin;
  };
}

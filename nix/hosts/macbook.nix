# The laptop: a MacBook with Apple's own processor.
{ config, ... }:
{
  hosts.darwin.macbook = {
    imports = [ config.flake.modules.darwin.mac ];

    nixpkgs.hostPlatform = "aarch64-darwin";
    system.stateVersion = 7;
  };
}

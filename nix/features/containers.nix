# Docker, and the person allowed to talk to it.
{ config, ... }:
{
  flake.modules.nixos.containers = {
    virtualisation.docker.enable = true;
    users.users.${config.me.user}.extraGroups = [ "docker" ];
  };
}

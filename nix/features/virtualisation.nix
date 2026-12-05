# For a machine that hosts guests of its own.
{ config, ... }:
{
  flake.modules.nixos.virtualisation = {
    virtualisation.libvirtd.enable = true;
    programs.virt-manager.enable = true;
    users.users.${config.me.user}.extraGroups = [
      "libvirtd"
      "kvm"
    ];
  };
}

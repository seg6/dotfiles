# For a machine that hosts guests of its own.
{
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
  users.users.null.extraGroups = [
    "libvirtd"
    "kvm"
  ];
}

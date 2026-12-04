# A libvirt guest for trying the configuration before it reaches real hardware.
{ lib, modulesPath, ... }:
{
  imports = [
    (modulesPath + "/profiles/qemu-guest.nix")
    ./disk.nix
    ../../profiles/desktop.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelParams = [
    "console=tty0"
    "console=ttyS0,115200"
  ];
  services.qemuGuest.enable = true;
  services.spice-vdagentd.enable = true;

  # Nothing here guards anything: the guest is reachable only from its host.
  users.users.null = {
    initialPassword = "nixos";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE8XO4IVuT3kcwFSfrjgFm9pfiQs2n8wJdAZsIj1fk21 nixos-vm-throwaway"
    ];
  };
  security.sudo.wheelNeedsPassword = false;

  # No GPU is passed through, and nobody is at the login screen.
  environment.sessionVariables.WLR_RENDERER_ALLOW_SOFTWARE = "1";
  services.displayManager.ly.enable = lib.mkForce false;
  services.greetd = {
    enable = true;
    settings = rec {
      initial_session = {
        command = "sway";
        user = "null";
      };
      default_session = initial_session;
    };
  };

  # The shell runs from the checkout the configuration is built from.
  home-manager.users.null.folio.checkout = "/home/null/dotfiles";

  system.stateVersion = "26.11";
}

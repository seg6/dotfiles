# A libvirt guest for trying the configuration before it reaches real hardware.
{ config, ... }:
let
  inherit (config.me) user;
  inherit (config.flake.modules.nixos) desktop;
in
{
  hosts.nixos.vm =
    {
      config,
      lib,
      modulesPath,
      ...
    }:
    {
      imports = [
        (modulesPath + "/profiles/qemu-guest.nix")
        ./_disk.nix
        desktop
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
      users.users.${user} = {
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
            inherit user;
          };
          default_session = initial_session;
        };
      };

      # The configuration is built from a checkout here, and the shell runs from it.
      checkout = "/home/${user}/dotfiles";
      hm.folio.checkout = config.checkout;

      system.stateVersion = "26.11";
    };
}

# The desk: Ryzen 7 7800X3D, an NVIDIA card, one 1440p display.
{ config, ... }:
let
  linux = ../../../dotfiles/linux;
in
{
  hosts.nixos.workstation =
    { pkgs, ... }:
    {
      imports = with config.flake.modules.nixos; [
        ./_hardware.nix
        desktop
        nvidia
        virtualisation
        spotify
      ];

      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;
      # The newest kernel. If a driver stops building against it, drop this line
      # for the long-term one.
      boot.kernelPackages = pkgs.linuxPackages_latest;

      environment.systemPackages = [ pkgs.discord ];
      # Fan curves. It reaches the fans through the it87 driver in _hardware.nix.
      programs.coolercontrol.enable = true;

      hm.xdg.configFile = {
        "sway/conf.d/90-workstation.conf".source = linux + "/sway/workstation/outputs.conf";
        "sway/conf.d/91-workstation-session.conf".source = linux + "/sway/workstation/session.conf";
      };

      system.stateVersion = "26.11";
    };
}

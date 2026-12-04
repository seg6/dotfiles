# The desk: Ryzen 7 7800X3D, an NVIDIA card, one 1440p display.
{ pkgs, dotfiles, ... }:
{
  imports = [
    ./hardware.nix
    ../../profiles/desktop.nix
    ../../modules/nixos/nvidia.nix
    ../../modules/nixos/virtualisation.nix
    ../../modules/nixos/spotify.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # The newest kernel. If a driver stops building against it, drop this line
  # for the long-term one.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  environment.systemPackages = [ pkgs.discord ];
  # Fan curves. It reaches the fans through the it87 driver in hardware.nix.
  programs.coolercontrol.enable = true;

  home-manager.users.null.xdg.configFile = {
    "sway/conf.d/90-workstation.conf".source = dotfiles + "/linux/sway/workstation/outputs.conf";
    "sway/conf.d/91-workstation-session.conf".source =
      dotfiles + "/linux/sway/workstation/session.conf";
  };

  system.stateVersion = "26.11";
}

# Applications every desk has. What only one machine runs is in its host folder.
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    scrcpy
    teams-for-linux
    anydesk
    beekeeper-studio
    jdk
    openvpn
  ];

  programs.obs-studio = {
    enable = true;
    enableVirtualCamera = true;
  };
  programs.localsend.enable = true;
  programs.openvpn3.enable = true;
  networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];
}

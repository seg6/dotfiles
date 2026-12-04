# The session itself: SwayFX, the login screen and what a compositor leans on.
{ pkgs, ... }:
{
  programs.sway = {
    enable = true;
    package = pkgs.swayfx;
    wrapperFeatures.gtk = true;
    extraPackages = [ ];
  };
  services.displayManager.ly.enable = true;

  security.polkit.enable = true;
  programs.dconf.enable = true;
  services.gvfs.enable = true;
  services.upower.enable = true;

  hardware.bluetooth.enable = true;
  services.blueman.enable = true;

  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin
      thunar-volman
    ];
  };

  # gsettings finds its schemas through XDG_DATA_DIRS, and NixOS keeps each
  # package's schemas in a folder of its own.
  environment.sessionVariables.XDG_DATA_DIRS =
    map (package: "${package}/share/gsettings-schemas/${package.name}")
      [
        pkgs.gsettings-desktop-schemas
        pkgs.gtk3
      ];

  environment.systemPackages = with pkgs; [
    exfatprogs
    ntfs3g
    xdg-user-dirs
    glib
  ];
}

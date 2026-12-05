# Applications with something to set up. What is only installed is in
# nix/packages; what only one machine runs is in its host file.
{ inputs, ... }:
{
  flake.modules.nixos.apps =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.teams-for-linux
        inputs.claude-desktop.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];

      programs.obs-studio = {
        enable = true;
        enableVirtualCamera = true;
      };
      programs.localsend.enable = true;
      programs.openvpn3.enable = true;
      networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];

      hm.xdg.dataFile."applications/teams-for-linux.desktop".source =
        ../../dotfiles/linux/applications/teams-for-linux.desktop;
    };

  flake.modules.darwin.apps.homebrew.casks = [
    "microsoft-teams"
    "claude"
  ];
}

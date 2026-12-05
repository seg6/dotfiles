# What every NixOS machine has, with or without a screen.
{
  imports = [ ../common.nix ];

  nix.settings = {
    trusted-users = [ "@wheel" ];
    auto-optimise-store = true;
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  i18n.defaultLocale = "en_US.UTF-8";

  networking.networkmanager.enable = true;
  services.tailscale.enable = true;
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  zramSwap.enable = true;
  # Lets binaries built for other distributions run: nvm's Node, AppImages,
  # tools dropped in ~/.local/bin.
  programs.nix-ld.enable = true;

  # Readable rebuild output and a diff of what changed. Run it with the flake
  # path (`nh os switch .`) so it doesn't need to know where the config lives.
  programs.nh.enable = true;
}

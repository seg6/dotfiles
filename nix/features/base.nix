# What every machine has, whatever else it is: Nix itself and how it is kept
# tidy, the clock, this repo's packages, and the account with its everyday
# home (shell, editor, git). nix/parts/hosts.nix gives it to every host.
{ config, inputs, ... }:
let
  inherit (config.flake.modules) nixos darwin homeManager;

  # What NixOS and macOS are told alike.
  shared =
    { pkgs, ... }:
    {
      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
      ];
      # The Quickshell fork the Mac runs is private. A GitHub token that may read
      # it is kept out of this repository, in a file read from here when present.
      nix.extraOptions = "!include /etc/nix/access-tokens.conf";
      nixpkgs.config.allowUnfree = true;
      nixpkgs.overlays = [ config.flake.overlays.default ];

      time.timeZone = "Europe/Berlin";

      environment.systemPackages = with pkgs; [
        git
        vim
        curl
      ];

      hm.imports = with homeManager; [
        scheme
        editor
        git
        rex
      ];
    };
in
{
  flake.modules.nixos.base = {
    imports = [
      shared
      inputs.disko.nixosModules.disko
      nixos.user
      nixos.shell
      nixos.packages
      nixos.dot
    ];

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
  };

  flake.modules.darwin.base = {
    imports = [
      shared
      inputs.nix-homebrew.darwinModules.nix-homebrew
      darwin.user
      darwin.shell
      darwin.packages
      darwin.dot
    ];

    nix.settings.trusted-users = [ "@admin" ];
    nix.optimise.automatic = true;
    nix.gc = {
      automatic = true;
      interval = {
        Weekday = 0;
        Hour = 4;
        Minute = 0;
      };
      options = "--delete-older-than 30d";
    };

    # macOS ties what an app may do to where it is and who signed it, so the
    # ones with windows come from Homebrew, which keeps them in /Applications
    # as their makers signed them. Nix says which, in the feature each belongs
    # to; Homebrew fetches.
    nix-homebrew = {
      enable = true;
      user = config.me.user;
      autoMigrate = true;
    };
    homebrew.enable = true;
  };
}

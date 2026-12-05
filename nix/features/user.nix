# The one person who logs in, and the home Home Manager makes for them. Any
# system module can add to that home through `hm`, which stands for
# home-manager.users.<me.user>: a feature's home half sits in the same file
# as its system half, under `hm`.
{ config, inputs, ... }:
let
  inherit (config) me;

  home =
    { config, lib, ... }:
    {
      options.hm = lib.mkOption {
        type = lib.types.deferredModule;
        default = { };
        description = "Added to the home of ${me.user}.";
      };

      config.home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        backupFileExtension = "before-nix";
        users.${me.user} = {
          imports = [ config.hm ];
          home.stateVersion = "26.11";
        };
      };
    };
in
{
  flake.modules.nixos.user =
    { pkgs, ... }:
    {
      imports = [
        inputs.home-manager.nixosModules.home-manager
        home
      ];

      programs.fish.enable = true;
      users.users.${me.user} = {
        isNormalUser = true;
        shell = pkgs.fish;
        extraGroups = [
          "wheel"
          "networkmanager"
          "video"
          "audio"
        ];
        openssh.authorizedKeys.keyFiles = [ me.key ];
      };
    };

  # macOS made the account; this only gives it fish.
  flake.modules.darwin.user =
    { pkgs, ... }:
    {
      imports = [
        inputs.home-manager.darwinModules.home-manager
        home
      ];

      programs.fish.enable = true;
      environment.shells = [ pkgs.fish ];

      # What is set for one user rather than the machine, the Dock or the key
      # repeat for instance, is set for this one.
      system.primaryUser = me.user;
      users.knownUsers = [ me.user ];
      users.users.${me.user} = {
        # The first account a Mac creates.
        uid = 501;
        home = "/Users/${me.user}";
        shell = pkgs.fish;
      };
    };
}

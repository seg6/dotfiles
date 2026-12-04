# The one person who logs in. macOS made the account; this only gives it fish.
{ pkgs, ... }:
{
  imports = [ ../home.nix ];

  programs.fish.enable = true;
  environment.shells = [ pkgs.fish ];

  # What is set for one user rather than the machine, the Dock or the key
  # repeat for instance, is set for this one.
  system.primaryUser = "null";
  users.knownUsers = [ "null" ];
  users.users.null = {
    # The first account a Mac creates.
    uid = 501;
    home = "/Users/null";
    shell = pkgs.fish;
  };
}

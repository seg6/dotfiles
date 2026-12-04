# What NixOS and macOS are told alike.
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

  time.timeZone = "Europe/Berlin";

  environment.systemPackages = with pkgs; [
    git
    vim
    curl
  ];
}

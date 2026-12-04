# The one person who logs in.
{ pkgs, dotfiles, ... }:
{
  imports = [ ../home.nix ];

  programs.fish.enable = true;
  users.users.null = {
    isNormalUser = true;
    shell = pkgs.fish;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "audio"
    ];
    openssh.authorizedKeys.keyFiles = [ (dotfiles + "/common/ssh/seg6.pub") ];
  };
}

# Git and SSH. The keys stay in 1Password; only their public halves are here.
{ config, ... }:
let
  me = {
    inherit (config.me) name email;
  };
  key = "~/.ssh/seg6.pub";
in
{
  flake.modules.homeManager.git = {
    programs.git = {
      enable = true;
      lfs.enable = true;
      settings = {
        user = me;
        init.defaultBranch = "main";
        push.autoSetupRemote = true;
        apply.whitespace = "fix";
        url."git@github.com:".insteadOf = "https://github.com/";
      };
      includes = [
        # Commits are signed only where they are mine alone.
        {
          condition = "gitdir:~/workspace/personal/";
          contents = {
            user = me // {
              signingkey = key;
            };
            gpg.format = "ssh";
            commit.gpgsign = true;
          };
        }
        # What one machine needs and no other.
        { path = "~/.config/git/local"; }
      ];
    };

    programs.gh = {
      enable = true;
      gitCredentialHelper.enable = true;
    };

    home.file.".ssh/seg6.pub".source = config.me.key;
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      includes = [ "~/.ssh/config.d/*" ];
      settings =
        let
          mine = {
            IdentityFile = key;
            IdentitiesOnly = true;
          };
        in
        {
          seg6 = mine // {
            HostName = "github.com";
            User = "git";
          };
          telefon = mine // {
            HostName = "192.168.2.127";
            Port = 8022;
            User = "u0_a364";
          };
          ipad = mine // {
            HostName = "192.168.2.128";
            User = "root";
            StrictHostKeyChecking = "accept-new";
            HostKeyAlgorithms = "+ssh-rsa";
            PubkeyAcceptedAlgorithms = "+ssh-rsa";
          };
          cmf = {
            HostName = "192.168.2.129";
            Port = 8022;
            User = "u0_a271";
            IdentityFile = "~/.ssh/cmf_automation";
            IdentitiesOnly = true;
          };
        };
    };
  };
}

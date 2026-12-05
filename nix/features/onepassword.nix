# 1Password holds the SSH keys: its agent signs commits and logs in to servers.
# The app and where its agent and signer live are each system's own; which
# vaults the agent offers is the same everywhere.
{ config, ... }:
let
  inherit (config.flake.modules) homeManager;
in
{
  flake.modules.homeManager.onepassword = {
    xdg.configFile."1Password/ssh/agent.toml".text = ''
      [[ssh-keys]]
      vault = "Keys & Secrets"

      [[ssh-keys]]
      vault = "Work"
    '';
  };

  flake.modules.nixos.onepassword = {
    programs._1password.enable = true;
    programs._1password-gui = {
      enable = true;
      polkitPolicyOwners = [ config.me.user ];
    };

    # A Flatpak browser reaches 1Password through `flatpak-spawn --host` (see
    # browser.nix), so the helper's parent is Flatpak's session helper rather
    # than the browser. 1Password only talks to parents it is told to trust.
    # It refuses a symlink here, hence the mode.
    environment.etc."1password/custom_allowed_browsers" = {
      text = ''
        .flatpak-session-helper-wrapped
        flatpak-session-helper
      '';
      mode = "0755";
    };

    hm = {
      imports = [
        homeManager.onepassword
        (
          { config, pkgs, ... }:
          let
            agent = "${config.home.homeDirectory}/.1password/agent.sock";
          in
          {
            home.sessionVariables.SSH_AUTH_SOCK = agent;
            programs.ssh.settings."*".IdentityAgent = agent;
            programs.git.settings.gpg.ssh.program = "${pkgs._1password-gui}/share/1password/op-ssh-sign";
          }
        )
      ];
    };
  };

  # The app comes from Homebrew, so its agent's socket and its signer are where
  # the app puts them.
  flake.modules.darwin.onepassword = {
    homebrew.casks = [
      "1password"
      "1password-cli"
    ];

    hm = {
      imports = [
        homeManager.onepassword
        (
          { config, ... }:
          let
            agent = "${config.home.homeDirectory}/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock";
          in
          {
            home.sessionVariables.SSH_AUTH_SOCK = agent;
            programs.ssh.settings."*".IdentityAgent = ''"${agent}"'';
            programs.git.settings.gpg.ssh.program = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
          }
        )
      ];
    };
  };
}

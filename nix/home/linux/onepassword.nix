# 1Password on Linux: its agent's socket and its signer, from the package.
{ config, pkgs, ... }:
let
  agent = "${config.home.homeDirectory}/.1password/agent.sock";
in
{
  home.sessionVariables.SSH_AUTH_SOCK = agent;
  programs.ssh.settings."*".IdentityAgent = agent;
  programs.git.settings.gpg.ssh.program = "${pkgs._1password-gui}/share/1password/op-ssh-sign";
}

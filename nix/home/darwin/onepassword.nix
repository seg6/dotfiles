# 1Password on the Mac: the app comes from Homebrew, so its agent's socket and
# its signer are where the app puts them.
{ config, ... }:
let
  agent = "${config.home.homeDirectory}/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock";
in
{
  home.sessionVariables.SSH_AUTH_SOCK = agent;
  programs.ssh.settings."*".IdentityAgent = ''"${agent}"'';
  programs.git.settings.gpg.ssh.program = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
}

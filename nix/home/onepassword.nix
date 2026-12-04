# Where 1Password runs, its agent holds the SSH keys and signs the commits.
{ pkgs, ... }:
let
  mac = pkgs.stdenv.hostPlatform.isDarwin;
in
{
  programs.ssh.settings."*".IdentityAgent =
    if mac then
      ''"~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"''
    else
      "~/.1password/agent.sock";
  programs.git.settings.gpg.ssh.program =
    if mac then
      "/Applications/1Password.app/Contents/MacOS/op-ssh-sign"
    else
      "${pkgs._1password-gui}/share/1password/op-ssh-sign";
}

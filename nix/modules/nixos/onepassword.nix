# 1Password holds the SSH keys: its agent signs commits and logs in to servers.
{
  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ "null" ];
  };
}

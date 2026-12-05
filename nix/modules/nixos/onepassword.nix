# 1Password holds the SSH keys: its agent signs commits and logs in to servers.
{
  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ "null" ];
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
}

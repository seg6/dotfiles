# Where 1Password runs, its agent holds the SSH keys and signs the commits.
# Where the agent and the signer live is each system's own:
# nix/home/linux/onepassword.nix, nix/home/darwin/onepassword.nix.
{
  xdg.configFile."1Password/ssh/agent.toml".text = ''
    [[ssh-keys]]
    vault = "Keys & Secrets"

    [[ssh-keys]]
    vault = "Work"
  '';
}

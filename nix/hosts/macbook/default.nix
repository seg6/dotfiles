# The laptop: a MacBook with Apple's own processor.
{
  imports = [ ../../profiles/mac.nix ];

  nixpkgs.hostPlatform = "aarch64-darwin";
  system.stateVersion = 7;
}

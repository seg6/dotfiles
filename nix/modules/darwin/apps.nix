# Applications. macOS ties what an app may do to where it is and who signed
# it, so the ones with windows come from Homebrew, which keeps them in
# /Applications as their makers signed them. Nix says which; Homebrew fetches.
{ pkgs, ... }:
{
  nix-homebrew = {
    enable = true;
    user = "null";
    autoMigrate = true;
  };

  homebrew = {
    enable = true;
    taps = [
      {
        name = "acsandmann/tap";
        trusted = true;
      }
    ];
    casks = [
      "1password"
      "1password-cli"
      "kitty"
      "microsoft-teams"
      "spotify"
    ];
    brews = [
      "acsandmann/tap/rift"
      # What the Quickshell fork's own build and gate use, for working on it.
      "qt"
      "cmake"
      "ninja"
      "cli11"
    ];
  };

  environment.systemPackages = with pkgs; [
    mas
    openvpn
    watch
  ];

  # Accessibility can only be given to an app the file picker can reach, and
  # Homebrew keeps Rift out of sight.
  system.activationScripts.postActivation.text = ''
    if [ -d /opt/homebrew/opt/rift/Rift.app ]; then
      ln -sfn /opt/homebrew/opt/rift/Rift.app /Applications/Rift.app
    fi
  '';
}

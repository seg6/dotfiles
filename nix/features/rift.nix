# Rift, the Mac's window manager: it keeps the desks, and comes back with them
# as they were if it falls over.
{ config, ... }:
let
  inherit (config.flake.lib) launchAgent;
in
{
  flake.modules.darwin.rift = {
    homebrew = {
      taps = [
        {
          name = "acsandmann/tap";
          trusted = true;
        }
      ];
      brews = [ "acsandmann/tap/rift" ];
    };

    # Accessibility can only be given to an app the file picker can reach, and
    # Homebrew keeps Rift out of sight.
    system.activationScripts.postActivation.text = ''
      if [ -d /opt/homebrew/opt/rift/Rift.app ]; then
        ln -sfn /opt/homebrew/opt/rift/Rift.app /Applications/Rift.app
      fi
    '';

    hm =
      { config, ... }:
      {
        xdg.configFile."rift/config.toml".source = ../../dotfiles/macos/rift.toml;

        launchd.agents.rift = {
          enable = true;
          config = launchAgent config "rift" {
            ProgramArguments = [
              "/opt/homebrew/opt/rift/Rift.app/Contents/MacOS/rift"
              "--restore"
            ];
            EnvironmentVariables = {
              LANG = "en_US.UTF-8";
              RUST_LOG = "error,warn";
            };
            StandardOutPath = "/tmp/rift.out.log";
            StandardErrorPath = "/tmp/rift.err.log";
          };
        };
      };
  };
}

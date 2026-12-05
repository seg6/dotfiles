# Helpers that more than one feature calls, as `config.flake.lib`.
{ lib, ... }:
{
  flake.lib = {
    # A launchd agent that starts with the Mac's session, written from the
    # home's configuration. Interactive, or macOS wakes the process too rarely
    # to draw every frame.
    launchAgent =
      home: name: settings:
      lib.recursiveUpdate {
        Label = "space.seg6.${name}";
        # launchd starts its agents with almost nothing on the PATH.
        EnvironmentVariables.PATH = lib.concatStringsSep ":" [
          "${home.home.homeDirectory}/.local/bin"
          "/etc/profiles/per-user/${home.home.username}/bin"
          "/run/current-system/sw/bin"
          "/opt/homebrew/bin"
          "/usr/local/bin"
          "/usr/bin"
          "/bin"
          "/usr/sbin"
          "/sbin"
        ];
        RunAtLoad = true;
        ProcessType = "Interactive";
        LimitLoadToSessionType = "Aqua";
        # Started again if it stops on an error.
        KeepAlive.SuccessfulExit = false;
      } settings;
  };
}

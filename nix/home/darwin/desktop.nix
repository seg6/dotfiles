# What the Mac's session is made of: the window manager's and the terminal's
# configuration, and the agents launchd starts at login.
{
  config,
  lib,
  pkgs,
  dotfiles,
  ...
}:
let
  macos = dotfiles + "/macos";
  home = config.home.homeDirectory;

  # launchd starts its agents with almost nothing on the PATH.
  path = lib.concatStringsSep ":" [
    "${home}/.local/bin"
    "/etc/profiles/per-user/${config.home.username}/bin"
    "/run/current-system/sw/bin"
    "/opt/homebrew/bin"
    "/usr/local/bin"
    "/usr/bin"
    "/bin"
    "/usr/sbin"
    "/sbin"
  ];

  # Interactive, or macOS wakes the process too rarely to draw every frame.
  agent =
    name: settings:
    lib.recursiveUpdate {
      Label = "space.seg6.${name}";
      EnvironmentVariables.PATH = path;
      RunAtLoad = true;
      ProcessType = "Interactive";
      LimitLoadToSessionType = "Aqua";
    } settings;
  again.KeepAlive.SuccessfulExit = false;
in
{
  folio.platform = "macos";

  home.file = {
    # Where screenshots are told to go has to exist.
    "Pictures/Screenshots/.keep".text = "";
  };
  xdg.configFile = {
    "rift/config.toml".source = macos + "/rift.toml";
    "kitty/desktop.conf".source = macos + "/kitty/desktop.conf";
    "kitty/display.py".source = macos + "/kitty/display.py";
  };

  launchd.agents = {
    folio = {
      enable = true;
      config = agent "folio" (
        again
        // {
          ProgramArguments = [
            "${home}/Applications/Quickshell.app/Contents/MacOS/Quickshell"
            "--config"
            "folio"
            "--no-duplicate"
          ];
          EnvironmentVariables = pkgs.quickshell-macos.environment;
        }
      );
    };
    # Rift keeps the desks, and comes back with them as they were if it falls over.
    rift = {
      enable = true;
      config = agent "rift" (
        again
        // {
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
        }
      );
    };
  };

  home.activation = {
    # Takes cmd+space (symbolic hotkey 64) from Spotlight, for the shell's
    # launcher. Added to the hotkeys macOS already has rather than replacing them.
    freeCommandSpace = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 \
        '<dict><key>enabled</key><false/><key>value</key><dict><key>type</key><string>standard</string><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>1048576</integer></array></dict></dict>'
      run /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
    '';
  };
}

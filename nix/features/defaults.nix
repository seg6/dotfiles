# What would otherwise be clicked through in System Settings.
{
  flake.modules.darwin.defaults = {
    system.defaults = {
      NSGlobalDomain = {
        ApplePressAndHoldEnabled = false;
        KeyRepeat = 2;
        InitialKeyRepeat = 15;
        "com.apple.mouse.tapBehavior" = 1;
        AppleShowAllExtensions = true;
        # Hidden until the pointer reaches the top edge, so the desktop shell's
        # top line shows the rest of the time.
        _HIHideMenuBar = true;
      };
      CustomUserPreferences.NSGlobalDomain.AppleMenuBarVisibleInFullscreen = false;
      trackpad.Clicking = true;

      finder = {
        AppleShowAllFiles = true;
        FXDefaultSearchScope = "SCcf";
        FXEnableExtensionChangeWarning = false;
        FXPreferredViewStyle = "Nlsv";
        ShowPathbar = true;
        ShowStatusBar = true;
      };

      dock = {
        autohide = true;
        expose-group-apps = true;
        mru-spaces = false;
        show-recents = false;
        tilesize = 44;
      };
      # A click on the desktop belongs to the shell, not to "show desktop".
      WindowManager.EnableStandardClickToShowDesktop = false;

      screencapture = {
        location = "~/Pictures/Screenshots";
        type = "png";
      };
    };

    # Where screenshots are told to go has to exist.
    hm.home.file."Pictures/Screenshots/.keep".text = "";
  };
}

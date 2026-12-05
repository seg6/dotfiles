# What the Sway session is made of: its configuration, the programs its
# bindings call, and the units that start with it.
{
  lib,
  pkgs,
  dotfiles,
  ...
}:
let
  inherit (import ../../palette.nix) colors line;
  linux = dotfiles + "/linux";

  # The lock screen for when the shell, which has its own, is not running.
  bare = lib.removePrefix "#";
  lock = lib.concatStringsSep " " (
    [ "swaylock -f" ]
    ++
      lib.mapAttrsToList
        (flag: color: "--${flag}${lib.optionalString (flag != "") "-"}color ${bare color}")
        {
          "" = colors.bg;
          inside = colors.bg;
          line = colors.bg;
          separator = colors.bg;
          inside-clear = colors.bg;
          inside-ver = colors.bg;
          inside-wrong = colors.bg;
          ring = colors.accent;
          ring-clear = colors.yellow;
          ring-ver = colors.cyan;
          ring-wrong = colors.red;
          key-hl = colors.fg;
          bs-hl = colors.red;
          text = colors.fg;
          text-clear = colors.fg;
          text-ver = colors.fg;
          text-wrong = colors.fg;
        }
  );
in
{
  folio.platform = "linux";

  home.packages = with pkgs; [
    grim
    slurp
    wl-clipboard
    cliphist
    wtype
    flameshot
    wf-recorder
    swayidle
    swaylock
    brightnessctl
    playerctl
    libnotify
    xdg-utils
    pavucontrol
    pasystray
    networkmanagerapplet
    mpv
    imv
    kitty
    quickshell
    # qsb, for rebuilding the shell's shaders after an edit.
    qt6.qtshadertools
  ];

  # What a face of the shell other than Folio asks of the frames and gaps.
  # The shell writes it, so it is a plain file and not a link into the store.
  home.activation.swayFace = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    [ -e "$HOME/.config/sway/face" ] || run install -D -m 644 /dev/null "$HOME/.config/sway/face"
  '';

  xdg.configFile = {
    "kitty/desktop.conf".source = linux + "/kitty/desktop.conf";
    "sway/config".source = linux + "/sway/config";
    # The configuration's colours. It also includes sway/face, which is the
    # shell's to write and so is only seeded below.
    "sway/theme".text = ''
      set $bg ${colors.bg}
      set $fg ${colors.fg}
      set $surface ${colors.surface}
      set $surface_alt ${colors.surface_alt}
      set $line ${line}
      set $accent ${colors.accent}
      set $dim ${colors.dim}
      set $urgent ${colors.red}

      set $lock ${lock}
      set $nagstyle "background=${colors.surface}; border=${colors.red}; border-bottom=${colors.surface_alt}; button-background=${colors.bg}; text=${colors.fg}; button-text=${colors.fg}; message-padding=12; button-padding=8"
    '';
    "dotfiles/lock".source = pkgs.writeShellScript "lock" "exec ${lock}";
  };
  xdg.dataFile."applications/teams-for-linux.desktop".source =
    linux + "/applications/teams-for-linux.desktop";

  home.file = {
    ".local/bin/desktop-menu" = {
      source = linux + "/bin/desktop-menu";
      executable = true;
    };
    ".local/bin/record-window" = {
      source = linux + "/bin/record-window";
      executable = true;
    };
    ".local/bin/polkit-agent".source =
      "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
  };

  systemd.user.services.desktop-shell = {
    Unit = {
      Description = "Desktop shell";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
      StartLimitIntervalSec = 30;
      StartLimitBurst = 5;
    };
    Service = {
      ExecStart = "${lib.getExe' pkgs.quickshell "qs"} -c folio --no-duplicate";
      # Qt on Sway has no desktop to ask which icon theme is in use.
      Environment = [ "QS_ICON_THEME=Folio" ];
      Restart = "on-failure";
      RestartSec = 2;
      KillMode = "process";
    };
    Install.WantedBy = [ "sway-session.target" ];
  };

  # Sway's configuration starts this target once the compositor is up.
  systemd.user.targets.sway-session.Unit = {
    Description = "Sway graphical session";
    Requires = [ "graphical-session.target" ];
    After = [ "graphical-session-pre.target" ];
  };
}

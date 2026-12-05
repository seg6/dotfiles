# The Linux session: SwayFX, the login screen and what a compositor leans on;
# Sway's configuration, the programs its bindings call, and the target the
# session's units start with.
{ ... }:
let
  linux = ../../dotfiles/linux;
in
{
  flake.modules.nixos.sway =
    { pkgs, ... }:
    {
      programs.sway = {
        enable = true;
        package = pkgs.swayfx;
        wrapperFeatures.gtk = true;
        extraPackages = [ ];
      };
      services.displayManager.ly.enable = true;

      security.polkit.enable = true;
      programs.dconf.enable = true;
      services.gvfs.enable = true;
      services.upower.enable = true;

      hardware.bluetooth.enable = true;
      services.blueman.enable = true;

      xdg.portal = {
        enable = true;
        wlr.enable = true;
        extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      };

      programs.thunar = {
        enable = true;
        plugins = with pkgs; [
          thunar-archive-plugin
          thunar-volman
        ];
      };

      # gsettings finds its schemas through XDG_DATA_DIRS, and NixOS keeps each
      # package's schemas in a folder of its own.
      environment.sessionVariables.XDG_DATA_DIRS =
        map (package: "${package}/share/gsettings-schemas/${package.name}")
          [
            pkgs.gsettings-desktop-schemas
            pkgs.gtk3
          ];

      environment.systemPackages = with pkgs; [
        exfatprogs
        ntfs3g
        xdg-user-dirs
        glib
      ];

      hm =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          # The lock screen for when the shell, which has its own, is not running.
          bare = lib.removePrefix "#";
          lock =
            { colors, ... }:
            lib.concatStringsSep " " (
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
          ];

          # What a face of the shell other than Folio asks of the frames and gaps.
          # The shell writes it, so it is a plain file and not a link into the store.
          home.activation.swayFace = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            [ -e "$HOME/.config/sway/face" ] || run install -D -m 644 /dev/null "$HOME/.config/sway/face"
          '';

          xdg.configFile = {
            "sway/config".source = linux + "/sway/config";
            # The configuration's colours. It also includes sway/face, which is the
            # shell's to write and so is only seeded below.
            "sway/theme".source = config.lib.scheme.current "sway";
            "dotfiles/lock".source = config.lib.scheme.current "lock";
          };
          scheme.files = {
            sway =
              {
                mode,
                colors,
                line,
                ...
              }@scheme:
              ''
                set $bg ${colors.bg}
                set $fg ${colors.fg}
                set $surface ${colors.surface}
                set $surface_alt ${colors.surface_alt}
                set $line ${line}
                set $accent ${colors.accent}
                set $dim ${colors.dim}
                set $urgent ${colors.red}

                set $lock ${lock scheme}
                set $nagstyle "background=${colors.surface}; border=${colors.red}; border-bottom=${colors.surface_alt}; button-background=${colors.bg}; text=${colors.fg}; button-text=${colors.fg}; message-padding=12; button-padding=8"

                # Windows out of focus fade toward the ground: black on a dark
                # scheme, the paper on a light one.
                dim_inactive_colors.unfocused ${if mode == "dark" then "#000000" else colors.bg}FF
              '';
            lock = scheme: pkgs.writeShellScript "lock" "exec ${lock scheme}";
          };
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

          # Sway's configuration starts this target once the compositor is up.
          systemd.user.targets.sway-session.Unit = {
            Description = "Sway graphical session";
            Requires = [ "graphical-session.target" ];
            After = [ "graphical-session-pre.target" ];
          };
        };
    };
}

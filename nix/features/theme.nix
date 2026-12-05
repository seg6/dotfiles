# How GTK applications look: adw-gtk3 recoloured with the scheme being worn,
# Folio's folders over Papirus, and the cursor. Light or dark is told through
# gsettings by `scheme`, so it is not set here.
{ ... }:
{
  flake.modules.nixos.theme = {
    hm =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        # "#rrggbb" as "r, g, b", for rgba().
        rgb =
          hex:
          lib.concatMapStringsSep ", " (at: toString (lib.fromHexString (builtins.substring at 2 hex))) [
            1
            3
            5
          ];

        define =
          { colors, ansi, ... }:
          lib.concatStrings (
            lib.mapAttrsToList (name: value: "@define-color ${name} ${value};\n") {
              window_bg_color = colors.bg;
              window_fg_color = colors.fg;
              view_bg_color = colors.bg_alt;
              view_fg_color = colors.fg;
              accent_color = colors.accent;
              accent_bg_color = colors.accent;
              accent_fg_color = colors.bg;
              headerbar_bg_color = colors.surface;
              headerbar_fg_color = colors.fg;
              headerbar_border_color = "rgba(${rgb colors.surface_alt}, 0.80)";
              headerbar_backdrop_color = "@window_bg_color";
              headerbar_shade_color = "rgba(0, 0, 0, 0.20)";
              card_bg_color = colors.surface;
              card_fg_color = colors.fg;
              card_shade_color = "rgba(0, 0, 0, 0.20)";
              dialog_bg_color = colors.surface;
              dialog_fg_color = colors.fg;
              popover_bg_color = colors.surface;
              popover_fg_color = colors.fg;
              destructive_color = colors.red;
              destructive_bg_color = colors.red;
              destructive_fg_color = colors.bg;
              success_color = colors.green;
              success_bg_color = colors.green;
              success_fg_color = colors.bg;
              warning_color = colors.yellow;
              warning_bg_color = colors.yellow;
              warning_fg_color = colors.bg;
              error_color = colors.red;
              error_bg_color = ansi.bright_red;
              error_fg_color = colors.bg;
              shade_color = "rgba(0, 0, 0, 0.20)";
              scrollbar_outline_color = "rgba(${rgb colors.surface_alt}, 0.50)";
              sidebar_bg_color = colors.bg_alt;
              sidebar_fg_color = colors.fg;
              sidebar_backdrop_color = colors.bg_alt;
              sidebar_shade_color = "rgba(0, 0, 0, 0.20)";
              # GTK 3 still asks for these older names.
              theme_bg_color = colors.bg;
              theme_fg_color = colors.fg;
              theme_base_color = colors.bg_alt;
              theme_text_color = colors.fg;
              theme_selected_bg_color = colors.accent;
              theme_selected_fg_color = colors.bg;
              borders = colors.surface_alt;
              unfocused_borders = colors.surface;
            }
          );

        # libadwaita 1.6 and later reads CSS custom properties instead.
        properties =
          { colors, ... }:
          ''
            :root {
            ${
              lib.concatStrings (
                lib.mapAttrsToList (name: value: "  --${name}: ${value};\n") {
                  accent-bg-color = colors.accent;
                  accent-fg-color = colors.bg;
                  accent-color = colors.accent;
                  window-bg-color = colors.bg;
                  window-fg-color = colors.fg;
                  view-bg-color = colors.bg_alt;
                  view-fg-color = colors.fg;
                  headerbar-bg-color = colors.surface;
                  headerbar-fg-color = colors.fg;
                  headerbar-backdrop-color = colors.surface;
                  headerbar-border-color = colors.surface_alt;
                  sidebar-bg-color = colors.bg_alt;
                  sidebar-fg-color = colors.fg;
                  sidebar-backdrop-color = colors.bg_alt;
                  card-bg-color = colors.surface;
                  card-fg-color = colors.fg;
                  dialog-bg-color = colors.surface;
                  dialog-fg-color = colors.fg;
                  popover-bg-color = colors.surface;
                  popover-fg-color = colors.fg;
                  destructive-bg-color = colors.red;
                  destructive-fg-color = colors.bg;
                  success-bg-color = colors.green;
                  success-fg-color = colors.bg;
                  warning-bg-color = colors.yellow;
                  warning-fg-color = colors.bg;
                  error-bg-color = colors.red;
                  error-fg-color = colors.bg;
                }
              )
            }}
          '';

        # A tinted scheme marks what matters as a pen would: what is chosen sits
        # on the purple wash, what is selected under the orange marker, and a
        # heading on a stroke across the lower part of its letters.
        marked =
          { tints, ... }:
          lib.optionalString (tints != null) ''

            @define-color accent_bg_color ${tints.purple.wash};
            @define-color accent_fg_color ${tints.purple.ink};
            @define-color accent_color ${tints.purple.ink};
            @define-color theme_selected_bg_color ${tints.purple.wash};
            @define-color theme_selected_fg_color ${tints.purple.ink};

            selection,
            *:selected selection,
            text selection,
            label selection {
              background-color: ${tints.orange.wash};
              color: ${tints.orange.ink};
            }

            .title-1,
            .title-2,
            .title-3,
            .title-4,
            .heading {
              background-image: linear-gradient(to bottom, transparent 40%, ${tints.purple.wash} 40%, ${tints.purple.wash} 92%, transparent 92%);
              padding: 0 4px;
            }
          '';
        # libadwaita reads the accent from these as well.
        markedRoot =
          { tints, ... }:
          lib.optionalString (tints != null) ''
            :root {
              --accent-bg-color: ${tints.purple.wash};
              --accent-fg-color: ${tints.purple.ink};
              --accent-color: ${tints.purple.ink};
            }
          '';
      in
      {
        # The theme is adw-gtk3 or adw-gtk3-dark, as the scheme is light or
        # dark; `scheme` says which through gsettings.
        gtk = {
          enable = true;
          iconTheme = {
            name = "Folio";
            package = pkgs.folio-icons;
          };
          font = {
            name = "Adwaita Sans";
            size = 12;
          };
          gtk3.extraConfig = {
            gtk-xft-antialias = 1;
            gtk-xft-hinting = 1;
            gtk-xft-hintstyle = "hintslight";
            gtk-xft-rgba = "rgb";
          };
        };
        xdg.configFile = {
          "gtk-3.0/gtk.css".source = config.lib.scheme.current "gtk3.css";
          "gtk-4.0/gtk.css".source = config.lib.scheme.current "gtk4.css";
        };
        scheme.files = {
          "gtk3.css" = scheme: define scheme + marked scheme;
          "gtk4.css" = scheme: define scheme + properties scheme + marked scheme + markedRoot scheme;
        };

        home.pointerCursor = {
          enable = true;
          name = "Adwaita";
          package = pkgs.adwaita-icon-theme;
          size = 24;
          gtk.enable = true;
        };

        # Folio's index names Papirus as the theme to fall back on.
        home.packages = [
          pkgs.papirus-icon-theme
          pkgs.adw-gtk3
        ];

        dconf.settings."org/gnome/desktop/interface".monospace-font-name = "Fantasque Sans Mono 12";
      };
  };
}

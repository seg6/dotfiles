# Spotify. On Linux it is restyled by Spicetify with a theme written from the
# palette; on the Mac it is Homebrew's app, as it comes.
{ config, inputs, ... }:
let
  inherit (config.palette) colors;
in
{
  flake.modules.nixos.spotify =
    { lib, pkgs, ... }:
    let
      bare = lib.removePrefix "#";

      # The stylesheet names palette roles as {{role}}.
      roles = colors // {
        edge = colors.surface_alt;
        ink = colors.surface_alt;
      };
      css = lib.replaceStrings (map (role: "{{${role}}}") (lib.attrNames roles)) (lib.attrValues roles) (
        builtins.readFile ../../dotfiles/common/theme/spotify.css
      );

      ini = lib.generators.toINI { } {
        Folio = lib.mapAttrs (_: bare) {
          text = colors.fg;
          subtext = colors.dim;
          main = colors.bg;
          sidebar = colors.bg_alt;
          player = colors.bg_alt;
          card = colors.surface;
          shadow = colors.surface_alt;
          selected-row = colors.surface_alt;
          button = colors.accent;
          button-active = colors.yellow;
          button-disabled = colors.surface_alt;
          tab-active = colors.surface_alt;
          notification = colors.surface;
          notification-error = colors.red;
          misc = colors.surface_alt;
        };
      };

      # Real files, not links: Spicetify appends to the stylesheet it is given.
      theme = pkgs.runCommand "spicetify-folio" { } ''
        mkdir $out
        cp ${pkgs.writeText "user.css" css} $out/user.css
        cp ${pkgs.writeText "color.ini" ini} $out/color.ini
      '';

      # Spotify's launcher exports LD_LIBRARY_PATH with its own libraries, and
      # every process Spotify starts inherits it. A libcurl in that path breaks
      # `flatpak` (and so the ilo browser) when Spotify opens a URL, such as the
      # sign-in page. This shim clears the variable for the xdg-open call only;
      # Spotify itself keeps it.
      xdgOpenShim = pkgs.writeShellScriptBin "xdg-open" ''
        unset LD_LIBRARY_PATH
        exec ${pkgs.xdg-utils}/bin/xdg-open "$@"
      '';

      spotifyPackage = pkgs.spotify.overrideAttrs (old: {
        postFixup = (old.postFixup or "") + ''
          substituteInPlace $out/share/spotify/spotify \
            --replace-fail 'exec -a' 'PATH=${xdgOpenShim}/bin:$PATH; exec -a'
        '';
      });
    in
    {
      imports = [ inputs.spicetify.nixosModules.default ];

      programs.spicetify = {
        enable = true;
        spotifyPackage = spotifyPackage;
        theme = {
          name = "Folio";
          src = theme;
          injectCss = true;
          replaceColors = true;
          overwriteAssets = false;
          sidebarConfig = false;
        };
        colorScheme = "Folio";
      };
    };

  flake.modules.darwin.spotify.homebrew.casks = [ "spotify" ];
}

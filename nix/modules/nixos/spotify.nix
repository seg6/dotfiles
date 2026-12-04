# Spotify, restyled by Spicetify with a theme written from the palette.
{
  lib,
  pkgs,
  inputs,
  dotfiles,
  ...
}:
let
  inherit (import ../../palette.nix) colors;
  bare = lib.removePrefix "#";

  # The stylesheet names palette roles as {{role}}.
  roles = colors // {
    edge = colors.surface_alt;
    ink = colors.surface_alt;
  };
  css = lib.replaceStrings (map (role: "{{${role}}}") (lib.attrNames roles)) (lib.attrValues roles) (
    builtins.readFile (dotfiles + "/common/theme/spotify.css")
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
in
{
  imports = [ inputs.spicetify.nixosModules.default ];

  programs.spicetify = {
    enable = true;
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
}

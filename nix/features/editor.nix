# Helix, built from its main branch by its own flake. Its settings are the
# TOML files in dotfiles/; its theme is written from the palette.
{ config, inputs, ... }:
let
  inherit (config.palette) colors;
in
{
  flake.modules.homeManager.editor =
    { lib, pkgs, ... }:
    let
      toml = file: builtins.fromTOML (builtins.readFile (../../dotfiles/common/helix + "/${file}"));
      bold = fg: bg: {
        inherit fg bg;
        modifiers = [ "bold" ];
      };
      curl = color: {
        underline = {
          inherit color;
          style = "curl";
        };
      };
    in
    {
      home.sessionVariables.EDITOR = "hx";

      programs.helix = {
        enable = true;
        # Helix's flake fetches every grammar while the configuration is being
        # evaluated. The twenty that live on smaller forges are left out: one of
        # those hosts not answering stopped the whole rebuild.
        package = inputs.helix.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
          includeGrammarIf = grammar: lib.hasPrefix "https://github.com/" grammar.source.git;
        };
        settings = toml "config.toml";
        languages = toml "languages.toml";

        # config.toml asks for the theme by this name.
        themes.generated = {
          palette = colors;

          "ui.background".bg = "bg";
          "ui.text" = "fg";
          "ui.text.focus" = {
            fg = "accent";
            modifiers = [ "bold" ];
          };
          "ui.text.inactive" = "dim";
          "ui.gutter".bg = "bg";
          "ui.linenr" = "dim";
          "ui.linenr.selected" = "accent";
          "ui.cursor" = {
            fg = "bg";
            bg = "accent";
          };
          "ui.cursor.match".bg = "surface_alt";
          "ui.cursorline.primary".bg = "surface";
          "ui.selection".bg = "surface_alt";
          "ui.statusline" = {
            fg = "fg";
            bg = "bg";
          };
          "ui.statusline.inactive" = {
            fg = "dim";
            bg = "bg";
          };
          "ui.statusline.normal" = bold "bg" "accent";
          "ui.statusline.insert" = bold "bg" "green";
          "ui.statusline.select" = bold "bg" "magenta";
          "ui.popup" = {
            fg = "fg";
            bg = "surface";
          };
          "ui.popup.info" = {
            fg = "fg";
            bg = "surface";
          };
          "ui.window" = "surface_alt";
          "ui.help" = {
            fg = "fg";
            bg = "surface";
          };
          "ui.menu" = {
            fg = "fg";
            bg = "surface";
          };
          "ui.menu.selected" = bold "bg" "accent";
          "ui.menu.scroll" = {
            fg = "dim";
            bg = "surface";
          };
          "ui.virtual" = "dim";
          "ui.virtual.inlay-hint" = "dim";
          "ui.virtual.jump-label" = bold "bg" "magenta";

          "comment" = {
            fg = "dim";
            modifiers = [ "italic" ];
          };
          "keyword" = "magenta";
          "keyword.control" = "magenta";
          "operator" = "magenta";
          "punctuation" = "fg";
          "string" = "green";
          "constant" = "accent";
          "constant.builtin" = "accent";
          "constant.numeric" = "red";
          "type" = "cyan";
          "type.builtin" = "cyan";
          "function" = "accent";
          "function.macro" = "magenta";
          "variable" = "fg";
          "variable.parameter" = "red";
          "variable.builtin" = "cyan";
          "constructor" = "accent";
          "attribute" = "cyan";
          "namespace" = "cyan";
          "label" = "accent";
          "special" = "magenta";

          "markup.heading" = {
            fg = "accent";
            modifiers = [ "bold" ];
          };
          "markup.bold".modifiers = [ "bold" ];
          "markup.italic".modifiers = [ "italic" ];
          "markup.link.url" = {
            fg = "cyan";
            modifiers = [ "underlined" ];
          };
          "markup.link.text" = "magenta";
          "markup.raw" = "green";
          "markup.list" = "accent";

          "diff.plus" = "green";
          "diff.minus" = "red";
          "diff.delta" = "accent";

          "error" = "red";
          "warning" = "yellow";
          "info" = "cyan";
          "hint" = "dim";
          "diagnostic.error" = curl "red";
          "diagnostic.warning" = curl "yellow";
          "diagnostic.info" = curl "cyan";
          "diagnostic.hint" = curl "dim";
        };
      };
    };
}

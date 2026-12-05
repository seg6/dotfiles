# Helix, built from its main branch by its own flake. Its settings are the
# TOML files in dotfiles/; its theme is written from the scheme being worn.
{ inputs, ... }:
{
  flake.modules.homeManager.editor =
    {
      config,
      lib,
      pkgs,
      ...
    }:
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

      # What every scheme's theme has: the editor around the code.
      frame = {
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

        "markup.bold".modifiers = [ "bold" ];
        "markup.italic".modifiers = [ "italic" ];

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

      # Code marked by the colour of its letters, nearly all of them shades of one.
      inked = {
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
        "markup.link.url" = {
          fg = "cyan";
          modifiers = [ "underlined" ];
        };
        "markup.link.text" = "magenta";
        "markup.raw" = "green";
        "markup.list" = "accent";
      };

      # Flatwhite's way: the letters stay the text colour, and what matters
      # sits on a wash of its hue. Names and calls are only bolder.
      tinted =
        let
          on = hue: {
            fg = "${hue}_ink";
            bg = "${hue}_wash";
          };
        in
        {
          "comment" = {
            fg = "dim";
            bg = "surface";
          };
          "keyword" = on "purple";
          "operator" = "fg";
          "punctuation" = "fg";
          "punctuation.bracket".modifiers = [ "bold" ];
          "string" = on "green";
          "constant" = on "blue";
          "special" = on "blue";
          "attribute" = on "blue";
          "variable.parameter" = on "blue";
          "namespace" = on "teal";
          "type" = "fg";
          "function" = {
            fg = "fg";
            modifiers = [ "bold" ];
          };
          "constructor" = "fg";
          "variable" = "fg";
          "label".modifiers = [ "bold" ];

          "markup.heading" = (on "purple") // {
            modifiers = [ "bold" ];
          };
          "markup.raw" = on "orange";
          "markup.link.url" = (on "blue") // {
            modifiers = [ "underlined" ];
          };
          "markup.link.text" = on "blue";
          "markup.link.label" = on "blue";
          "markup.quote" = on "teal";
          "markup.list" = on "purple";

          # The frame as Flatwhite draws it: the gutter a band of its own,
          # the cursor and the statusline the text colour turned over, the
          # modes on a wash.
          "ui.text.focus" = {
            fg = "fg";
            modifiers = [ "bold" ];
          };
          "ui.gutter".bg = "surface";
          "ui.linenr" = {
            fg = "dim";
            bg = "surface";
          };
          "ui.linenr.selected" = bold "surface" "fg";
          "ui.cursor" = {
            fg = "bg";
            bg = "fg";
          };
          "ui.cursor.match" = {
            fg = "fg";
            bg = "surface_alt";
          };
          "ui.statusline" = bold "bg" "fg";
          "ui.statusline.inactive" = {
            fg = "bg";
            bg = "dim";
          };
          "ui.statusline.normal" = bold "bg" "fg";
          "ui.statusline.insert" = bold "purple_ink" "purple_wash";
          "ui.statusline.select" = bold "teal_ink" "teal_wash";
          "ui.menu.selected" = bold "purple_ink" "purple_wash";
          # What is selected is gone over with the orange marker.
          "ui.selection" = on "orange";
          "ui.selection.primary" = on "orange";
          "ui.virtual.ruler".bg = "surface";
          "ui.virtual.whitespace" = "surface_alt";
          "ui.virtual.jump-label" = bold "orange_ink" "orange_wash";
          "diff.delta" = "yellow";
          "warning" = on "orange";
          "info" = on "orange";
          "diagnostic.warning" = curl "yellow";
          "diagnostic.info" = curl "yellow";
        };

      theme =
        {
          colors,
          tints,
          helix,
          ...
        }:
        let
          washes = lib.concatMapAttrs (hue: tint: {
            "${hue}_ink" = tint.ink;
            "${hue}_wash" = tint.wash;
          }) (if tints == null then { } else tints);
        in
        if helix != null then
          helix
        else
          frame
          // (if tints == null then inked else tinted)
          // {
            palette = colors // washes;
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
      };

      # config.toml asks for the theme by this name. Helix reads it again on
      # SIGUSR1, which `scheme` sends.
      xdg.configFile."helix/themes/generated.toml".source = config.lib.scheme.current "helix.toml";
      scheme.files."helix.toml" =
        scheme: (pkgs.formats.toml { }).generate "helix-theme.toml" (theme scheme);
    };
}

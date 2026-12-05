# Folio's colours, as schemes. Everything with a colour in it is written from
# these, read as `config.palette` by any file under nix/. Each scheme is worn
# whole; `scheme NAME` changes which one, without a rebuild (features/scheme.nix).
#
# A scheme has
#   mode    dark or light, for what asks the system (GTK, macOS);
#   colors  the roles, the same in every scheme;
#   line    fg laid a third of the way toward bg, for window borders;
#   ansi    the terminal's sixteen;
#   tints   null, or a wash and an ink for each of five hues. A scheme with
#           tints marks code the way Flatwhite does: most of it in the text
#           colour, what matters on a pale ground of its hue;
#   helix   (optional) a whole Helix theme, worn in place of one written from
#           the roles: `{ inherits = "<bundled theme>"; }`.
{ lib, ... }:
let
  schemes = {
    # The one there was first: black, bone and one red.
    mono = {
      mode = "dark";
      colors = {
        bg = "#0d0d0e";
        bg_alt = "#0a0a0b";
        surface = "#1c1b1a";
        surface_alt = "#343330";
        fg = "#e6e1d5";
        dim = "#8b877d";
        accent = "#e6e1d5";
        red = "#ff4a2b";
        green = "#c9c4b8";
        yellow = "#d9d4c7";
        blue = "#a39f95";
        magenta = "#b7b2a6";
        cyan = "#bdb8ac";
      };
      line = "#99968f";
      ansi = {
        black = "#0a0a0b";
        red = "#ff4a2b";
        green = "#c9c4b8";
        yellow = "#d9d4c7";
        blue = "#a39f95";
        magenta = "#b7b2a6";
        cyan = "#bdb8ac";
        white = "#e6e1d5";
        bright_black = "#5f5c55";
        bright_red = "#ff7a62";
        bright_green = "#e6e1d5";
        bright_yellow = "#f1ede3";
        bright_blue = "#c9c4b8";
        bright_magenta = "#d9d4c7";
        bright_cyan = "#e6e1d5";
        bright_white = "#ffffff";
      };
      tints = null;
    };

    # Mono turned over: ink on paper, the same red.
    paper = {
      mode = "light";
      colors = {
        bg = "#f2efe8";
        bg_alt = "#f8f6f1";
        surface = "#e6e2d8";
        surface_alt = "#cfcabe";
        fg = "#1d1c1a";
        dim = "#77736a";
        accent = "#1d1c1a";
        red = "#e0391b";
        green = "#3a3834";
        yellow = "#2a2926";
        blue = "#5a574f";
        magenta = "#46443e";
        cyan = "#504d46";
      };
      line = "#64625e";
      ansi = {
        black = "#1d1c1a";
        red = "#e0391b";
        green = "#3a3834";
        yellow = "#2a2926";
        blue = "#5a574f";
        magenta = "#46443e";
        cyan = "#504d46";
        white = "#cfcabe";
        bright_black = "#77736a";
        bright_red = "#f0583c";
        bright_green = "#5a574f";
        bright_yellow = "#46443e";
        bright_blue = "#77736a";
        bright_magenta = "#5a574f";
        bright_cyan = "#504d46";
        bright_white = "#e6e2d8";
      };
      tints = null;
    };

    # Flatwhite, after Dmitry Biletskyy's theme for Atom, which Helix carries too.
    flatwhite = {
      mode = "light";
      colors = {
        bg = "#f7f3ee";
        bg_alt = "#fcfaf7";
        surface = "#f1ece4";
        surface_alt = "#dcd3c6";
        fg = "#605a52";
        dim = "#93836c";
        # Flatwhite has no bright accent: what stands out is darker, or on a wash.
        accent = "#605a52";
        red = "#e5372a";
        green = "#81895d";
        yellow = "#c08a24";
        blue = "#7382a0";
        magenta = "#9c739c";
        cyan = "#5f8c7d";
      };
      line = "#938d85";
      ansi = {
        black = "#605a52";
        red = "#c4321f";
        green = "#6d7a3a";
        yellow = "#9a6a0c";
        blue = "#4f6493";
        magenta = "#8a5a8a";
        cyan = "#3f7a69";
        white = "#b9a992";
        bright_black = "#93836c";
        bright_red = "#e5372a";
        bright_green = "#81895d";
        bright_yellow = "#c08a24";
        bright_blue = "#7382a0";
        bright_magenta = "#9c739c";
        bright_cyan = "#5f8c7d";
        bright_white = "#dcd3c6";
      };
      tints = {
        orange = {
          ink = "#5b5143";
          wash = "#f7e0c3";
        };
        green = {
          ink = "#525643";
          wash = "#e2e9c1";
        };
        teal = {
          ink = "#465953";
          wash = "#d2ebe3";
        };
        blue = {
          ink = "#4c5361";
          wash = "#dde4f2";
        };
        purple = {
          ink = "#614c61";
          wash = "#f1ddf1";
        };
      };
    };

    # Flatwhite's way of marking, after dark: the washes deepened, the inks
    # lightened, on roasted brown.
    longblack = {
      mode = "dark";
      colors = {
        bg = "#1e1b18";
        bg_alt = "#191714";
        surface = "#272320";
        surface_alt = "#3a342e";
        fg = "#d9d0c3";
        dim = "#8f8372";
        accent = "#d9d0c3";
        red = "#ff5f4a";
        green = "#b4bc8c";
        yellow = "#d9a64a";
        blue = "#9aa9c8";
        magenta = "#c49ac4";
        cyan = "#86b5a5";
      };
      line = "#9b958c";
      ansi = {
        black = "#191714";
        red = "#ff5f4a";
        green = "#a3ad78";
        yellow = "#d9a64a";
        blue = "#8a9bc0";
        magenta = "#b98cb9";
        cyan = "#7aa999";
        white = "#d9d0c3";
        bright_black = "#5e554b";
        bright_red = "#ff8a78";
        bright_green = "#c4cc9c";
        bright_yellow = "#ecc078";
        bright_blue = "#b3c0dc";
        bright_magenta = "#d6b2d6";
        bright_cyan = "#a3cfc0";
        bright_white = "#f3ede4";
      };
      tints = {
        orange = {
          ink = "#f0d7b4";
          wash = "#3d2f1f";
        };
        green = {
          ink = "#dbe3b6";
          wash = "#2e3320";
        };
        teal = {
          ink = "#c4e3d8";
          wash = "#1f3530";
        };
        blue = {
          ink = "#d3dcef";
          wash = "#262f42";
        };
        purple = {
          ink = "#ecd3ec";
          wash = "#3a2639";
        };
      };
    };

    # Protesilaos Stavrou's Modus Operandi, the tinted variant: black ink on
    # warm paper, every colour chosen to read at the highest contrast. Helix
    # wears its own port of it whole, not one written from these roles.
    operandi = {
      mode = "light";
      colors = {
        bg = "#fbf7f0";
        bg_alt = "#efe9dd";
        surface = "#efe9dd";
        surface_alt = "#dfd5cf";
        fg = "#000000";
        dim = "#595959";
        accent = "#000000";
        red = "#a60000";
        green = "#006800";
        yellow = "#6f5500";
        blue = "#0031a9";
        magenta = "#721045";
        cyan = "#005e8b";
      };
      line = "#9f9690";
      ansi = {
        black = "#000000";
        red = "#a60000";
        green = "#006800";
        yellow = "#6f5500";
        blue = "#0031a9";
        magenta = "#721045";
        cyan = "#005e8b";
        white = "#a6a6a6";
        bright_black = "#595959";
        bright_red = "#972500";
        bright_green = "#00663f";
        bright_yellow = "#884900";
        bright_blue = "#3548cf";
        bright_magenta = "#531ab6";
        bright_cyan = "#005f5f";
        bright_white = "#c9b9b0";
      };
      tints = null;
      helix.inherits = "modus_operandi_tinted";
    };
  };

  # The cursor and selection follow from the roles; a scheme names a Helix
  # theme to wear only when it has one of its own.
  complete =
    _: scheme:
    {
      helix = null;
    }
    // scheme
    // {
      ansi = scheme.ansi // {
        cursor = scheme.colors.fg;
        selection = scheme.colors.surface_alt;
      };
    };

  # Worn on a fresh home, and by what cannot change without a rebuild: Spotify's
  # theme and the folder icons.
  default = "mono";
in
{
  options.palette = lib.mkOption {
    type = lib.types.attrs;
    readOnly = true;
  };

  config.palette = {
    schemes = lib.mapAttrs complete schemes;
    inherit default;
  }
  // (lib.mapAttrs complete schemes).${default};
}

package schemes

import "maps"

// A Helix theme is a table of scopes. A value is a palette name, or a table
// of fg, bg, modifiers and underline.
type style = map[string]any

func bold(fg, bg string) style {
	return style{"fg": fg, "bg": bg, "modifiers": []string{"bold"}}
}

func curl(color string) style {
	return style{"underline": style{"color": color, "style": "curl"}}
}

func with(base style, extra style) style {
	out := maps.Clone(base)
	maps.Copy(out, extra)
	return out
}

// What every scheme's theme has: the editor around the code.
func helixFrame() style {
	return style{
		"ui.background":          style{"bg": "bg"},
		"ui.text":                "fg",
		"ui.text.focus":          style{"fg": "accent", "modifiers": []string{"bold"}},
		"ui.text.inactive":       "dim",
		"ui.gutter":              style{"bg": "bg"},
		"ui.linenr":              "dim",
		"ui.linenr.selected":     "accent",
		"ui.cursor":              style{"fg": "bg", "bg": "accent"},
		"ui.cursor.match":        style{"bg": "surface_alt"},
		"ui.cursorline.primary":  style{"bg": "surface"},
		"ui.selection":           style{"bg": "surface_alt"},
		"ui.statusline":          style{"fg": "fg", "bg": "bg"},
		"ui.statusline.inactive": style{"fg": "dim", "bg": "bg"},
		"ui.statusline.normal":   bold("bg", "accent"),
		"ui.statusline.insert":   bold("bg", "green"),
		"ui.statusline.select":   bold("bg", "magenta"),
		"ui.popup":               style{"fg": "fg", "bg": "surface"},
		"ui.popup.info":          style{"fg": "fg", "bg": "surface"},
		"ui.window":              "surface_alt",
		"ui.help":                style{"fg": "fg", "bg": "surface"},
		"ui.menu":                style{"fg": "fg", "bg": "surface"},
		"ui.menu.selected":       bold("bg", "accent"),
		"ui.menu.scroll":         style{"fg": "dim", "bg": "surface"},
		"ui.virtual":             "dim",
		"ui.virtual.inlay-hint":  "dim",
		"ui.virtual.jump-label":  bold("bg", "magenta"),

		"markup.bold":   style{"modifiers": []string{"bold"}},
		"markup.italic": style{"modifiers": []string{"italic"}},

		"diff.plus":  "green",
		"diff.minus": "red",
		"diff.delta": "accent",

		"error":              "red",
		"warning":            "yellow",
		"info":               "cyan",
		"hint":               "dim",
		"diagnostic.error":   curl("red"),
		"diagnostic.warning": curl("yellow"),
		"diagnostic.info":    curl("cyan"),
		"diagnostic.hint":    curl("dim"),
	}
}

// Code marked by the colour of its letters, nearly all of them shades of one.
func helixInked() style {
	return style{
		"comment":            style{"fg": "dim", "modifiers": []string{"italic"}},
		"keyword":            "magenta",
		"keyword.control":    "magenta",
		"operator":           "magenta",
		"punctuation":        "fg",
		"string":             "green",
		"constant":           "accent",
		"constant.builtin":   "accent",
		"constant.numeric":   "red",
		"type":               "cyan",
		"type.builtin":       "cyan",
		"function":           "accent",
		"function.macro":     "magenta",
		"variable":           "fg",
		"variable.parameter": "red",
		"variable.builtin":   "cyan",
		"constructor":        "accent",
		"attribute":          "cyan",
		"namespace":          "cyan",
		"label":              "accent",
		"special":            "magenta",

		"markup.heading":   style{"fg": "accent", "modifiers": []string{"bold"}},
		"markup.link.url":  style{"fg": "cyan", "modifiers": []string{"underlined"}},
		"markup.link.text": "magenta",
		"markup.raw":       "green",
		"markup.list":      "accent",
	}
}

// Flatwhite's way: the letters stay the text colour, and what matters sits on
// a wash of its hue. Names and calls are only bolder.
func helixTinted() style {
	on := func(hue string) style { return style{"fg": hue + "_ink", "bg": hue + "_wash"} }
	return style{
		"comment":             style{"fg": "dim", "bg": "surface"},
		"keyword":             on("purple"),
		"operator":            "fg",
		"punctuation":         "fg",
		"punctuation.bracket": style{"modifiers": []string{"bold"}},
		"string":              on("green"),
		"constant":            on("blue"),
		"special":             on("blue"),
		"attribute":           on("blue"),
		"variable.parameter":  on("blue"),
		"namespace":           on("teal"),
		"type":                "fg",
		"function":            style{"fg": "fg", "modifiers": []string{"bold"}},
		"constructor":         "fg",
		"variable":            "fg",
		"label":               style{"modifiers": []string{"bold"}},

		"markup.heading":    with(on("purple"), style{"modifiers": []string{"bold"}}),
		"markup.raw":        on("orange"),
		"markup.link.url":   with(on("blue"), style{"modifiers": []string{"underlined"}}),
		"markup.link.text":  on("blue"),
		"markup.link.label": on("blue"),
		"markup.quote":      on("teal"),
		"markup.list":       on("purple"),

		// The frame as Flatwhite draws it: the gutter a band of its own, the
		// cursor and the statusline the text colour turned over, the modes on
		// a wash.
		"ui.text.focus":          style{"fg": "fg", "modifiers": []string{"bold"}},
		"ui.gutter":              style{"bg": "surface"},
		"ui.linenr":              style{"fg": "dim", "bg": "surface"},
		"ui.linenr.selected":     bold("surface", "fg"),
		"ui.cursor":              style{"fg": "bg", "bg": "fg"},
		"ui.cursor.match":        style{"fg": "fg", "bg": "surface_alt"},
		"ui.statusline":          bold("bg", "fg"),
		"ui.statusline.inactive": style{"fg": "bg", "bg": "dim"},
		"ui.statusline.normal":   bold("bg", "fg"),
		"ui.statusline.insert":   bold("purple_ink", "purple_wash"),
		"ui.statusline.select":   bold("teal_ink", "teal_wash"),
		"ui.menu.selected":       bold("purple_ink", "purple_wash"),
		// What is selected is gone over with the orange marker.
		"ui.selection":          on("orange"),
		"ui.selection.primary":  on("orange"),
		"ui.virtual.ruler":      style{"bg": "surface"},
		"ui.virtual.whitespace": "surface_alt",
		"ui.virtual.jump-label": bold("orange_ink", "orange_wash"),
		"diff.delta":            "yellow",
		"warning":               on("orange"),
		"info":                  on("orange"),
		"diagnostic.warning":    curl("yellow"),
		"diagnostic.info":       curl("yellow"),
	}
}

// helixTheme is the scheme's theme, or the bundled one it names.
func helixTheme(s Scheme) style {
	if s.Helix != "" {
		return style{"inherits": s.Helix}
	}
	theme := helixFrame()
	palette := style{}
	for role, value := range s.Colors {
		palette[role] = value
	}
	if s.Tinted() {
		maps.Copy(theme, helixTinted())
		for hue, tint := range s.Tints {
			palette[hue+"_ink"] = tint.Ink
			palette[hue+"_wash"] = tint.Wash
		}
	} else {
		maps.Copy(theme, helixInked())
	}
	theme["palette"] = palette
	return theme
}

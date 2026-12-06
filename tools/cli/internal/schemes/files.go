package schemes

import (
	"bytes"
	"encoding/json"
	"fmt"
	"sort"
	"strings"

	"github.com/BurntSushi/toml"
)

// Output is one file of a scheme's folder.
type Output struct {
	Data       []byte
	Executable bool
}

// Files is everything one scheme's folder holds, by path within it.
func Files(s Scheme, spotifyCSS string) (map[string]Output, error) {
	files := map[string]Output{}
	text := func(name, content string) { files[name] = Output{Data: []byte(content)} }

	text("mode", s.Mode)
	text("kitty.conf", kitty(s))
	text("tmux.conf", tmux(s))
	text("fzf", fzf(s))
	text("fish", fish(s))
	text("sway", sway(s))
	text("hypr.lua", hypr(s))
	files["lock"] = Output{Data: []byte("#!/bin/sh\nexec " + lock(s) + "\n"), Executable: true}
	text("gtk3.css", gtkDefine(s)+gtkMarked(s))
	text("gtk4.css", gtkDefine(s)+gtkProperties(s)+gtkMarked(s)+gtkMarkedRoot(s))

	ws, err := encodeTOML(wsTheme(s))
	if err != nil {
		return nil, fmt.Errorf("ws.toml: %w", err)
	}
	files["ws.toml"] = Output{Data: ws}

	helix, err := encodeTOML(helixTheme(s))
	if err != nil {
		return nil, fmt.Errorf("helix.toml: %w", err)
	}
	files["helix.toml"] = Output{Data: helix}

	colors, err := folioColors(s)
	if err != nil {
		return nil, fmt.Errorf("colors.json: %w", err)
	}
	files["colors.json"] = Output{Data: colors}

	for name, data := range icons(s) {
		files["icons/Folio/"+name] = Output{Data: []byte(data)}
	}
	css, err := spotify(s, spotifyCSS)
	if err != nil {
		return nil, fmt.Errorf("spicetify: %w", err)
	}
	text("spicetify/user.css", css)
	text("spicetify/color.ini", spotifyColors(s))
	return files, nil
}

func encodeTOML(value any) ([]byte, error) {
	var buffer bytes.Buffer
	err := toml.NewEncoder(&buffer).Encode(value)
	return buffer.Bytes(), err
}

// sorted runs over a map's keys in order.
func sorted[V any](m map[string]V, each func(key string, value V)) {
	keys := make([]string, 0, len(m))
	for key := range m {
		keys = append(keys, key)
	}
	sort.Strings(keys)
	for _, key := range keys {
		each(key, m[key])
	}
}

func bare(hex string) string { return strings.TrimPrefix(hex, "#") }

func kitty(s Scheme) string {
	var b strings.Builder
	fmt.Fprintf(&b, "background %s\nforeground %s\ncursor %s\nselection_background %s\nselection_foreground %s\n\n",
		s.C("bg"), s.C("fg"), s.C("fg"), s.C("surface_alt"), s.C("fg"))
	for i, name := range ansiNames {
		fmt.Fprintf(&b, "color%d %s\n", i, s.ANSI[name])
	}
	fmt.Fprintf(&b, "\nactive_tab_foreground %s\nactive_tab_background %s\ninactive_tab_foreground %s\ninactive_tab_background %s\n",
		s.C("fg"), s.C("bg"), s.C("dim"), s.C("bg"))
	// What is selected is gone over with the orange marker; the tab in use
	// with the purple.
	if s.Tinted() {
		fmt.Fprintf(&b, "\nselection_background %s\nselection_foreground %s\nurl_color %s\nactive_tab_foreground %s\nactive_tab_background %s\n",
			s.On("orange").Wash, s.On("orange").Ink, s.On("blue").Ink, s.On("purple").Ink, s.On("purple").Wash)
	}
	return b.String()
}

func tmux(s Scheme) string {
	var b strings.Builder
	for _, role := range []string{"bg", "fg", "dim", "red", "surface", "surface_alt"} {
		fmt.Fprintf(&b, "set -g @%s \"%s\"\n", role, s.C(role))
	}
	on := func(hue string) string { return "fg=" + s.On(hue).Ink + ",bg=" + s.On(hue).Wash }
	// A tinted scheme marks as a pen would, a cell of room each side; the
	// others underline and turn over, as they always have.
	marks := map[string]string{
		"pad":           "",
		"here_style":    "fg=" + s.C("fg") + ",bg=default,underscore",
		"session_style": "fg=" + s.C("fg") + ",bg=default",
		"prefix_style":  "fg=" + s.C("red") + ",bg=default",
		"message_style": "fg=" + s.C("bg") + ",bg=" + s.C("fg"),
		"mode_style":    "fg=" + s.C("bg") + ",bg=" + s.C("fg"),
	}
	if s.Tinted() {
		marks = map[string]string{
			"pad":           " ",
			"here_style":    on("purple"),
			"session_style": on("teal"),
			"prefix_style":  on("orange"),
			"message_style": on("blue"),
			"mode_style":    on("orange"),
		}
	}
	sorted(marks, func(name, value string) { fmt.Fprintf(&b, "set -g @%s \"%s\"\n", name, value) })
	return b.String()
}

func wsTheme(s Scheme) map[string]any {
	colors := map[string]string{
		"foreground":          s.C("fg"),
		"accent":              s.C("accent"),
		"muted":               s.C("dim"),
		"session":             s.C("green"),
		"branch":              s.C("cyan"),
		"warning":             s.C("yellow"),
		"error":               s.C("red"),
		"selected_foreground": s.C("bg"),
	}
	if s.Tinted() {
		colors["selected_foreground"] = s.On("purple").Ink
		colors["selected_background"] = s.On("purple").Wash
	}
	return map[string]any{"ui": map[string]any{"colors": colors}}
}

// fzf reads this each time it starts. Its own colours are for a dark
// terminal; these follow the scheme.
func fzf(s Scheme) string {
	// On a tinted scheme the match is only bolder, and the line chosen sits on a wash.
	hl, chosen := s.C("red"), s.C("surface")
	if s.Tinted() {
		hl, chosen = s.C("fg")+":bold:underline", s.On("purple").Wash
	}
	return strings.Join([]string{
		"--color=" + s.Mode, "fg:-1", "bg:-1", "hl:" + hl, "fg+:" + s.C("fg"), "bg+:" + chosen,
		"hl+:" + hl, "info:" + s.C("dim"), "border:" + s.C("surface_alt"), "prompt:" + s.C("fg"),
		"pointer:" + s.C("fg"), "marker:" + s.C("red"), "spinner:" + s.C("dim"), "header:" + s.C("dim"),
	}, ",") + "\n"
}

// The prompt's parts that a tinted scheme marks.
var promptParts = []string{"status", "ssh", "dir", "branch", "mode_insert", "mode_normal"}

// The command line's colours. A scheme with tints marks it as Helix marks
// code; the others keep fish's own. `scheme` sets dotfiles_scheme, and every
// fish reads this again when it changes.
func fish(s Scheme) string {
	if !s.Tinted() {
		marks := make([]string, len(promptParts))
		for i, part := range promptParts {
			marks[i] = "fish_prompt_mark_" + part
		}
		return "fish_config theme choose default\nset -e -g " + strings.Join(marks, " ") + "\n"
	}
	// Fish would read "#" as the start of a comment; set_color takes the hex bare.
	c := func(role string) string { return bare(s.C(role)) }
	on := func(hue string) string { return bare(s.On(hue).Ink) + " --background=" + bare(s.On(hue).Wash) }
	var b strings.Builder
	set := func(prefix string, values map[string]string) {
		sorted(values, func(name, value string) { fmt.Fprintf(&b, "set -g %s%s %s\n", prefix, name, value) })
	}
	set("fish_", map[string]string{
		"color_normal":                    c("fg"),
		"color_command":                   c("fg") + " --bold",
		"color_keyword":                   on("purple"),
		"color_quote":                     on("green"),
		"color_param":                     c("fg"),
		"color_option":                    on("blue"),
		"color_redirection":               c("dim"),
		"color_end":                       c("dim"),
		"color_operator":                  c("dim"),
		"color_escape":                    on("orange"),
		"color_comment":                   c("dim") + " --background=" + c("surface"),
		"color_error":                     c("red"),
		"color_autosuggestion":            c("dim"),
		"color_valid_path":                "--underline",
		"color_search_match":              "--background=" + bare(s.On("orange").Wash),
		"color_selection":                 "--background=" + bare(s.On("orange").Wash),
		"color_cancel":                    c("dim"),
		"pager_color_prefix":              c("fg") + " --bold",
		"pager_color_completion":          c("fg"),
		"pager_color_description":         c("dim"),
		"pager_color_progress":            c("dim"),
		"pager_color_selected_background": "--background=" + bare(s.On("purple").Wash),
	})
	set("fish_prompt_mark_", map[string]string{
		"status":      c("red") + " --background=" + bare(s.On("orange").Wash),
		"ssh":         on("blue"),
		"dir":         on("teal"),
		"branch":      on("green"),
		"mode_insert": on("purple"),
		"mode_normal": on("orange"),
	})
	return b.String()
}

// The lock screen for when the shell, which has its own, is not running.
func lock(s Scheme) string {
	flags := map[string]string{
		"":             s.C("bg"),
		"inside":       s.C("bg"),
		"line":         s.C("bg"),
		"separator":    s.C("bg"),
		"inside-clear": s.C("bg"),
		"inside-ver":   s.C("bg"),
		"inside-wrong": s.C("bg"),
		"ring":         s.C("accent"),
		"ring-clear":   s.C("yellow"),
		"ring-ver":     s.C("cyan"),
		"ring-wrong":   s.C("red"),
		"key-hl":       s.C("fg"),
		"bs-hl":        s.C("red"),
		"text":         s.C("fg"),
		"text-clear":   s.C("fg"),
		"text-ver":     s.C("fg"),
		"text-wrong":   s.C("fg"),
	}
	parts := []string{"swaylock -f"}
	sorted(flags, func(flag, color string) {
		if flag != "" {
			flag += "-"
		}
		parts = append(parts, "--"+flag+"color "+bare(color))
	})
	return strings.Join(parts, " ")
}

func sway(s Scheme) string {
	ground, shadow, shadowInactive := "#000000", "#0000008C", "#0000004D"
	if s.Mode == "light" {
		ground, shadow, shadowInactive = s.C("bg"), "#00000030", "#00000018"
	}
	return fmt.Sprintf(`set $bg %s
set $fg %s
set $surface %s
set $surface_alt %s
set $line %s
set $accent %s
set $dim %s
set $urgent %s

set $lock %s
set $nagstyle "background=%s; border=%s; border-bottom=%s; button-background=%s; text=%s; button-text=%s; message-padding=12; button-padding=8"

# Windows out of focus fade toward the ground: black on a dark
# scheme, the paper on a light one.
dim_inactive_colors.unfocused %sFF

# Shadows deep on a dark scheme, faint on paper.
shadow_color %s
shadow_inactive_color %s
`, s.C("bg"), s.C("fg"), s.C("surface"), s.C("surface_alt"), s.Line, s.C("accent"), s.C("dim"), s.C("red"),
		lock(s), s.C("surface"), s.C("red"), s.C("surface_alt"), s.C("bg"), s.C("fg"), s.C("fg"), ground, shadow, shadowInactive)
}

// Hyprland's share of the scheme, a Lua file its config requires.
func hypr(s Scheme) string {
	// Hyprland dims only toward black, so the paper of a light scheme is
	// dimmed less, or it turns grey.
	dim, shadow, shadowInactive := "0.22", "rgba(0000008c)", "rgba(0000004d)"
	if s.Mode == "light" {
		dim, shadow, shadowInactive = "0.1", "rgba(00000030)", "rgba(00000018)"
	}
	return fmt.Sprintf(`-- Written by schemes for the worn scheme; hyprland.lua requires it.
hl.config({
    general = {
        col = {
            active_border = "rgb(%s)",
            inactive_border = "rgb(%s)",
        },
    },
    decoration = {
        dim_strength = %s,
        shadow = {
            color = "%s",
            color_inactive = "%s",
        },
    },
    misc = {
        background_color = "rgb(%s)",
    },
})
`, bare(s.Line), bare(s.C("surface_alt")), dim, shadow, shadowInactive, bare(s.C("bg")))
}

// Folio's palette. The tints ride along under their own key, for the marker
// strokes.
func folioColors(s Scheme) ([]byte, error) {
	colors := map[string]any{}
	for role, value := range s.Colors {
		colors[role] = value
	}
	if s.Tinted() {
		colors["tints"] = s.Tints
	}
	return json.Marshal(colors)
}

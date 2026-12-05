package schemes

import (
	"fmt"
	"strconv"
	"strings"
)

// "#rrggbb" as "r, g, b", for rgba().
func rgb(hex string) string {
	parts := make([]string, 3)
	for i := range parts {
		value, _ := strconv.ParseUint(hex[1+2*i:3+2*i], 16, 8)
		parts[i] = strconv.FormatUint(value, 10)
	}
	return strings.Join(parts, ", ")
}

// adw-gtk3 recoloured: GTK 3's named colours, which GTK 4 reads as well.
func gtkDefine(s Scheme) string {
	c := s.C
	shade := "rgba(0, 0, 0, 0.20)"
	var b strings.Builder
	sorted(map[string]string{
		"window_bg_color":          c("bg"),
		"window_fg_color":          c("fg"),
		"view_bg_color":            c("bg_alt"),
		"view_fg_color":            c("fg"),
		"accent_color":             c("accent"),
		"accent_bg_color":          c("accent"),
		"accent_fg_color":          c("bg"),
		"headerbar_bg_color":       c("surface"),
		"headerbar_fg_color":       c("fg"),
		"headerbar_border_color":   "rgba(" + rgb(c("surface_alt")) + ", 0.80)",
		"headerbar_backdrop_color": "@window_bg_color",
		"headerbar_shade_color":    shade,
		"card_bg_color":            c("surface"),
		"card_fg_color":            c("fg"),
		"card_shade_color":         shade,
		"dialog_bg_color":          c("surface"),
		"dialog_fg_color":          c("fg"),
		"popover_bg_color":         c("surface"),
		"popover_fg_color":         c("fg"),
		"destructive_color":        c("red"),
		"destructive_bg_color":     c("red"),
		"destructive_fg_color":     c("bg"),
		"success_color":            c("green"),
		"success_bg_color":         c("green"),
		"success_fg_color":         c("bg"),
		"warning_color":            c("yellow"),
		"warning_bg_color":         c("yellow"),
		"warning_fg_color":         c("bg"),
		"error_color":              c("red"),
		"error_bg_color":           s.ANSI["bright_red"],
		"error_fg_color":           c("bg"),
		"shade_color":              shade,
		"scrollbar_outline_color":  "rgba(" + rgb(c("surface_alt")) + ", 0.50)",
		"sidebar_bg_color":         c("bg_alt"),
		"sidebar_fg_color":         c("fg"),
		"sidebar_backdrop_color":   c("bg_alt"),
		"sidebar_shade_color":      shade,
		// GTK 3 still asks for these older names.
		"theme_bg_color":          c("bg"),
		"theme_fg_color":          c("fg"),
		"theme_base_color":        c("bg_alt"),
		"theme_text_color":        c("fg"),
		"theme_selected_bg_color": c("accent"),
		"theme_selected_fg_color": c("bg"),
		"borders":                 c("surface_alt"),
		"unfocused_borders":       c("surface"),
	}, func(name, value string) { fmt.Fprintf(&b, "@define-color %s %s;\n", name, value) })
	return b.String()
}

// libadwaita 1.6 and later reads CSS custom properties instead.
func gtkProperties(s Scheme) string {
	c := s.C
	var b strings.Builder
	b.WriteString(":root {\n")
	sorted(map[string]string{
		"accent-bg-color":          c("accent"),
		"accent-fg-color":          c("bg"),
		"accent-color":             c("accent"),
		"window-bg-color":          c("bg"),
		"window-fg-color":          c("fg"),
		"view-bg-color":            c("bg_alt"),
		"view-fg-color":            c("fg"),
		"headerbar-bg-color":       c("surface"),
		"headerbar-fg-color":       c("fg"),
		"headerbar-backdrop-color": c("surface"),
		"headerbar-border-color":   c("surface_alt"),
		"sidebar-bg-color":         c("bg_alt"),
		"sidebar-fg-color":         c("fg"),
		"sidebar-backdrop-color":   c("bg_alt"),
		"card-bg-color":            c("surface"),
		"card-fg-color":            c("fg"),
		"dialog-bg-color":          c("surface"),
		"dialog-fg-color":          c("fg"),
		"popover-bg-color":         c("surface"),
		"popover-fg-color":         c("fg"),
		"destructive-bg-color":     c("red"),
		"destructive-fg-color":     c("bg"),
		"success-bg-color":         c("green"),
		"success-fg-color":         c("bg"),
		"warning-bg-color":         c("yellow"),
		"warning-fg-color":         c("bg"),
		"error-bg-color":           c("red"),
		"error-fg-color":           c("bg"),
	}, func(name, value string) { fmt.Fprintf(&b, "  --%s: %s;\n", name, value) })
	b.WriteString("}\n")
	return b.String()
}

// A tinted scheme marks what matters as a pen would: what is chosen sits on
// the purple wash, what is selected under the orange marker, and a heading on
// a stroke across the lower part of its letters.
func gtkMarked(s Scheme) string {
	if !s.Tinted() {
		return ""
	}
	purple, orange := s.On("purple"), s.On("orange")
	return fmt.Sprintf(`
@define-color accent_bg_color %[1]s;
@define-color accent_fg_color %[2]s;
@define-color accent_color %[2]s;
@define-color theme_selected_bg_color %[1]s;
@define-color theme_selected_fg_color %[2]s;

selection,
*:selected selection,
text selection,
label selection {
  background-color: %[3]s;
  color: %[4]s;
}

.title-1,
.title-2,
.title-3,
.title-4,
.heading {
  background-image: linear-gradient(to bottom, transparent 40%%, %[1]s 40%%, %[1]s 92%%, transparent 92%%);
  padding: 0 4px;
}
`, purple.Wash, purple.Ink, orange.Wash, orange.Ink)
}

// libadwaita reads the accent from these as well.
func gtkMarkedRoot(s Scheme) string {
	if !s.Tinted() {
		return ""
	}
	purple := s.On("purple")
	return fmt.Sprintf(":root {\n  --accent-bg-color: %s;\n  --accent-fg-color: %s;\n  --accent-color: %s;\n}\n",
		purple.Wash, purple.Ink, purple.Ink)
}

package schemes

import (
	"fmt"
	"sort"
	"strings"
)

// The Folio icon theme: folders drawn in the scheme, everything else
// Papirus's. ~/.local/share/icons/Folio leads to the worn scheme's copy.
const iconIndex = `[Icon Theme]
Name=Folio
Comment=Folio folders and Papirus desktop icons
Inherits=%s,Papirus,Adwaita,hicolor
Directories=scalable/places

[scalable/places]
Size=48
Type=Scalable
MinSize=16
MaxSize=256
Context=Places
`

// Each folder is the same shape with a mark of its own cut into it.
var folderMarks = map[string]string{
	"folder":           "",
	"user-home":        `<path d="m15 29 7-6 7 6v8H15z"/>`,
	"folder-download":  `<path d="M20 22h4v8h5l-7 7-7-7h5z"/>`,
	"folder-documents": `<path d="M17 22h11v14H17zm2 3v2h7v-2zm0 5v2h7v-2z" fill-rule="evenodd"/>`,
	"folder-music":     `<path d="M24 21h5v4h-3v9a4 4 0 1 1-3-4v-9z"/>`,
	"folder-pictures":  `<path d="M13 34 20 25l5 6 4-5 7 8z"/>`,
	"folder-videos":    `<path d="m18 23 13 7-13 7z"/>`,
	"folder-desktop":   `<path d="M13 22h20v12h-8v3h-4v-3h-8zm3 3v6h14v-6z" fill-rule="evenodd"/>`,
}

func icons(s Scheme) map[string]string {
	// Papirus draws its panel icons light for a dark panel, and dark in its
	// Light variant: the tray's icons follow the scheme's mode.
	papirus := "Papirus-Dark"
	if s.Mode == "light" {
		papirus = "Papirus-Light"
	}
	files := map[string]string{"index.theme": fmt.Sprintf(iconIndex, papirus)}
	for name, mark := range folderMarks {
		svg := `<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">` +
			`<path fill="` + s.C("surface_alt") + `" d="M6 11h14l4 5h19v27H6z"/>` +
			`<path fill="` + s.C("accent") + `" d="M3 7h15l4 5h20v27H3z"/>` +
			`<path fill="` + s.C("bg") + `" d="M3 17h39v3H3z" opacity=".32"/>`
		if mark != "" {
			svg += `<g fill="` + s.C("bg") + `">` + mark + `</g>`
		}
		files["scalable/places/"+name+".svg"] = svg + "</svg>"
	}
	return files
}

// Spotify, restyled by Spicetify: ~/.config/spicetify/Themes/Folio leads to
// the worn scheme's copy. The stylesheet names palette roles as {{role}}.
func spotify(s Scheme, stylesheet string) (string, error) {
	roles := map[string]string{"edge": s.C("surface_alt"), "ink": s.C("surface_alt")}
	for role, value := range s.Colors {
		roles[role] = value
	}
	// Longer names first, so {{bg_alt}} is not read as {{bg}} and more.
	names := make([]string, 0, len(roles))
	for name := range roles {
		names = append(names, name)
	}
	sort.Slice(names, func(i, j int) bool { return len(names[i]) > len(names[j]) })
	pairs := make([]string, 0, 2*len(names))
	for _, name := range names {
		pairs = append(pairs, "{{"+name+"}}", roles[name])
	}
	css := strings.NewReplacer(pairs...).Replace(stylesheet)
	if at := strings.Index(css, "{{"); at >= 0 {
		end := strings.Index(css[at:], "}}")
		if end < 0 {
			end = len(css) - at - 2
		}
		return "", fmt.Errorf("spotify.css names %s, which is not a palette role", css[at:at+end+2])
	}
	return css, nil
}

func spotifyColors(s Scheme) string {
	var b strings.Builder
	b.WriteString("[Folio]\n")
	sorted(map[string]string{
		"text":               s.C("fg"),
		"subtext":            s.C("dim"),
		"main":               s.C("bg"),
		"sidebar":            s.C("bg_alt"),
		"player":             s.C("bg_alt"),
		"card":               s.C("surface"),
		"shadow":             s.C("surface_alt"),
		"selected-row":       s.C("surface_alt"),
		"button":             s.C("accent"),
		"button-active":      s.C("yellow"),
		"button-disabled":    s.C("surface_alt"),
		"tab-active":         s.C("surface_alt"),
		"notification":       s.C("surface"),
		"notification-error": s.C("red"),
		"misc":               s.C("surface_alt"),
	}, func(key, value string) { fmt.Fprintf(&b, "%s=%s\n", key, bare(value)) })
	return b.String()
}

// Package schemes writes every colour scheme of theme/schemes.toml out whole,
// a folder each, under ~/.config/dotfiles/schemes. ~/.config/dotfiles/current
// leads to the one being worn; `scheme NAME` (dotfiles/common/bin/scheme)
// moves it and tells what is running to look again. Each program's config
// links to its file under current.
package schemes

import (
	"fmt"
	"os"
	"regexp"
	"sort"

	"github.com/BurntSushi/toml"
)

// Tint is one of a tinted scheme's marker pens: a pale wash to go over a word
// with, and an ink for the word itself.
type Tint struct {
	Ink  string `toml:"ink" json:"ink"`
	Wash string `toml:"wash" json:"wash"`
}

// Scheme is one scheme of the file, its name filled in from its table.
type Scheme struct {
	Name   string            `toml:"-"`
	Title  string            `toml:"title"`
	Mode   string            `toml:"mode"`
	Line   string            `toml:"line"`
	Helix  string            `toml:"helix"`
	Colors map[string]string `toml:"colors"`
	ANSI   map[string]string `toml:"ansi"`
	Tints  map[string]Tint   `toml:"tints"`
}

// Tinted says whether the scheme marks things the way Flatwhite does.
func (s Scheme) Tinted() bool { return len(s.Tints) > 0 }

// C is a colour role, as "#rrggbb".
func (s Scheme) C(role string) string { return s.Colors[role] }

// On is a hue's tint.
func (s Scheme) On(hue string) Tint { return s.Tints[hue] }

// File is the whole of theme/schemes.toml.
type File struct {
	Default string
	Schemes []Scheme // by name
}

var (
	roles = []string{"bg", "bg_alt", "surface", "surface_alt", "fg", "dim", "accent",
		"red", "green", "yellow", "blue", "magenta", "cyan"}
	ansiNames = []string{"black", "red", "green", "yellow", "blue", "magenta", "cyan", "white",
		"bright_black", "bright_red", "bright_green", "bright_yellow",
		"bright_blue", "bright_magenta", "bright_cyan", "bright_white"}
	hues     = []string{"orange", "green", "teal", "blue", "purple"}
	hexColor = regexp.MustCompile(`^#[0-9a-fA-F]{6}$`)
)

// Load reads and checks theme/schemes.toml.
func Load(path string) (File, error) {
	var raw map[string]toml.Primitive
	meta, err := toml.DecodeFile(path, &raw)
	if err != nil {
		return File{}, err
	}
	var file File
	for name, value := range raw {
		if name == "default" {
			if err := meta.PrimitiveDecode(value, &file.Default); err != nil {
				return File{}, fmt.Errorf("default: %w", err)
			}
			continue
		}
		scheme := Scheme{Name: name}
		if err := meta.PrimitiveDecode(value, &scheme); err != nil {
			return File{}, fmt.Errorf("%s: %w", name, err)
		}
		if err := scheme.check(); err != nil {
			return File{}, fmt.Errorf("%s: %w", name, err)
		}
		file.Schemes = append(file.Schemes, scheme)
	}
	if undecoded := meta.Undecoded(); len(undecoded) > 0 {
		return File{}, fmt.Errorf("unknown key %s", undecoded[0])
	}
	sort.Slice(file.Schemes, func(i, j int) bool { return file.Schemes[i].Name < file.Schemes[j].Name })
	if _, ok := file.Find(file.Default); !ok {
		return File{}, fmt.Errorf("default %q is not a scheme", file.Default)
	}
	return file, nil
}

// Find is the scheme of that name.
func (f File) Find(name string) (Scheme, bool) {
	for _, scheme := range f.Schemes {
		if scheme.Name == name {
			return scheme, true
		}
	}
	return Scheme{}, false
}

func (s Scheme) check() error {
	if s.Mode != "dark" && s.Mode != "light" {
		return fmt.Errorf("mode is %q, not dark or light", s.Mode)
	}
	if !hexColor.MatchString(s.Line) {
		return fmt.Errorf("line %q is not #rrggbb", s.Line)
	}
	for _, role := range roles {
		if !hexColor.MatchString(s.Colors[role]) {
			return fmt.Errorf("colors.%s %q is not #rrggbb", role, s.Colors[role])
		}
	}
	if len(s.Colors) != len(roles) {
		return fmt.Errorf("colors has %d roles; there are %d", len(s.Colors), len(roles))
	}
	for _, name := range ansiNames {
		if !hexColor.MatchString(s.ANSI[name]) {
			return fmt.Errorf("ansi.%s %q is not #rrggbb", name, s.ANSI[name])
		}
	}
	if len(s.ANSI) != len(ansiNames) {
		return fmt.Errorf("ansi has %d colours; there are %d", len(s.ANSI), len(ansiNames))
	}
	if s.Tinted() {
		for _, hue := range hues {
			tint, ok := s.Tints[hue]
			if !ok || !hexColor.MatchString(tint.Ink) || !hexColor.MatchString(tint.Wash) {
				return fmt.Errorf("tints.%s needs an ink and a wash, each #rrggbb", hue)
			}
		}
		if len(s.Tints) != len(hues) {
			return fmt.Errorf("tints has %d hues; there are %d", len(s.Tints), len(hues))
		}
	}
	return nil
}

func exists(path string) bool {
	_, err := os.Stat(path)
	return err == nil
}

package schemes

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"strings"
)

// Paths says where things are read from and written to.
type Paths struct {
	Repo       string // the checkout: theme/schemes.toml, dotfiles/common/theme/spotify.css
	ConfigHome string // ~/.config
	DataHome   string // ~/.local/share
}

func (p Paths) here() string { return filepath.Join(p.ConfigHome, "dotfiles") }

// Write writes every scheme into a fresh folder, puts it in place of the old
// one at once, and makes sure a scheme is worn and the links that lead into
// the worn one are there. It returns the scheme worn.
func Write(p Paths) (string, error) {
	file, err := Load(filepath.Join(p.Repo, "theme/schemes.toml"))
	if err != nil {
		return "", fmt.Errorf("theme/schemes.toml: %w", err)
	}
	stylesheet, err := os.ReadFile(filepath.Join(p.Repo, "dotfiles/common/theme/spotify.css"))
	if err != nil {
		return "", err
	}

	here := p.here()
	if err := os.MkdirAll(here, 0o755); err != nil {
		return "", err
	}
	fresh, err := os.MkdirTemp(here, ".schemes-")
	if err != nil {
		return "", err
	}
	defer os.RemoveAll(fresh)
	if err := os.Chmod(fresh, 0o755); err != nil {
		return "", err
	}

	type entry struct {
		Name  string `json:"name"`
		Title string `json:"title,omitempty"`
		Mode  string `json:"mode"`
	}
	var index []entry
	for _, scheme := range file.Schemes {
		files, err := Files(scheme, string(stylesheet))
		if err != nil {
			return "", fmt.Errorf("%s: %w", scheme.Name, err)
		}
		for name, output := range files {
			path := filepath.Join(fresh, scheme.Name, name)
			if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
				return "", err
			}
			mode := os.FileMode(0o644)
			if output.Executable {
				mode = 0o755
			}
			if err := os.WriteFile(path, output.Data, mode); err != nil {
				return "", err
			}
		}
		index = append(index, entry{scheme.Name, scheme.Title, scheme.Mode})
	}
	data, err := json.Marshal(index)
	if err != nil {
		return "", err
	}
	if err := os.WriteFile(filepath.Join(fresh, "index.json"), data, 0o644); err != nil {
		return "", err
	}

	// The old folder steps aside and the new one takes its name. `current`
	// names schemes/<name>, so it leads into the new one from then on.
	target := filepath.Join(here, "schemes")
	old := target + ".old"
	os.RemoveAll(old)
	if info, err := os.Lstat(target); err == nil {
		if info.Mode()&os.ModeSymlink != 0 {
			// A link left by an earlier way of doing this.
			os.Remove(target)
		} else if err := os.Rename(target, old); err != nil {
			return "", err
		}
	}
	if err := os.Rename(fresh, target); err != nil {
		return "", err
	}
	os.RemoveAll(old)

	// Worn from the first run on; and again if the one worn is gone.
	current := filepath.Join(here, "current")
	worn := ""
	if link, err := os.Readlink(current); err == nil && exists(current) {
		worn = filepath.Base(link)
	}
	if _, ok := file.Find(worn); !ok {
		worn = file.Default
		if err := relink(current, "schemes/"+worn); err != nil {
			return "", err
		}
	}

	// Each program's config reads its colours from a place of its own; that
	// place leads to the file of the worn scheme.
	for link, to := range Links(p) {
		if err := os.MkdirAll(filepath.Dir(link), 0o755); err != nil {
			return "", err
		}
		if err := relink(link, to); err != nil {
			return "", err
		}
	}
	return worn, nil
}

// Links is every link into the worn scheme: where a program reads, and what
// of the scheme it reads there.
func Links(p Paths) map[string]string {
	current := filepath.Join(p.here(), "current")
	config := func(path string) string { return filepath.Join(p.ConfigHome, path) }
	of := func(file string) string { return filepath.Join(current, file) }
	links := map[string]string{
		config("kitty/current-theme.conf"):     of("kitty.conf"),
		config("helix/themes/generated.toml"):  of("helix.toml"),
		config("tmux/theme.conf"):              of("tmux.conf"),
		config("ws/theme.toml"):                of("ws.toml"),
		config("quickshell/folio/colors.json"): of("colors.json"),
	}
	if runtime.GOOS == "linux" {
		links[config("sway/theme")] = of("sway")
		links[config("hypr/theme.lua")] = of("hypr.lua")
		links[config("dotfiles/lock")] = of("lock")
		links[config("gtk-3.0/gtk.css")] = of("gtk3.css")
		links[config("gtk-4.0/gtk.css")] = of("gtk4.css")
		links[config("spicetify/Themes/Folio")] = of("spicetify")
		links[filepath.Join(p.DataHome, "icons/Folio")] = of("icons/Folio")
	}
	return links
}

// relink makes path a link to target, replacing a link but never a file or
// folder someone put there.
func relink(path, target string) error {
	if existing, err := os.Readlink(path); err == nil {
		if existing == target {
			return nil
		}
		if err := os.Remove(path); err != nil {
			return err
		}
	} else if _, err := os.Lstat(path); err == nil {
		return fmt.Errorf("%s is in the way: move it, and run this again", path)
	}
	return os.Symlink(target, path)
}

// Default paths, from the environment.
func DefaultPaths() (Paths, error) {
	home, err := os.UserHomeDir()
	if err != nil {
		return Paths{}, err
	}
	p := Paths{
		Repo:       os.Getenv("DOTFILES"),
		ConfigHome: os.Getenv("XDG_CONFIG_HOME"),
		DataHome:   os.Getenv("XDG_DATA_HOME"),
	}
	if p.Repo == "" {
		p.Repo = filepath.Join(home, "workspace/personal/dotfiles")
	}
	if p.ConfigHome == "" {
		p.ConfigHome = filepath.Join(home, ".config")
	}
	if p.DataHome == "" {
		p.DataHome = filepath.Join(home, ".local/share")
	}
	if !exists(filepath.Join(p.Repo, "theme/schemes.toml")) {
		return Paths{}, fmt.Errorf("no checkout at %s: set DOTFILES", strings.TrimSuffix(p.Repo, "/"))
	}
	return p, nil
}

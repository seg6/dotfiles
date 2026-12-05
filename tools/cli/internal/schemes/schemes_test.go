package schemes

import (
	"flag"
	"os"
	"path/filepath"
	"testing"
)

// The files each scheme is written as, kept in testdata: checked against what
// Nix wrote when the schemes moved here. `go test ./internal/schemes -update`
// writes them again after a change meant to alter them.
var update = flag.Bool("update", false, "write testdata from what is generated now")

func TestFiles(t *testing.T) {
	file, err := Load("testdata/schemes.toml")
	if err != nil {
		t.Fatal(err)
	}
	stylesheet, err := os.ReadFile("testdata/spotify.css")
	if err != nil {
		t.Fatal(err)
	}
	for _, scheme := range file.Schemes {
		files, err := Files(scheme, string(stylesheet))
		if err != nil {
			t.Fatalf("%s: %v", scheme.Name, err)
		}
		for name, output := range files {
			path := filepath.Join("testdata", scheme.Name, name)
			if *update {
				os.MkdirAll(filepath.Dir(path), 0o755)
				if err := os.WriteFile(path, output.Data, 0o644); err != nil {
					t.Fatal(err)
				}
				continue
			}
			want, err := os.ReadFile(path)
			if err != nil {
				t.Errorf("%s/%s: %v", scheme.Name, name, err)
				continue
			}
			if string(want) != string(output.Data) {
				t.Errorf("%s/%s differs from testdata:\n%s", scheme.Name, name, output.Data)
			}
		}
	}
}

// The checkout's schemes are the ones under test, so the test says so when
// they drift apart.
func TestTestdataIsTheRepo(t *testing.T) {
	for _, pair := range [][2]string{
		{"testdata/schemes.toml", "../../../../theme/schemes.toml"},
		{"testdata/spotify.css", "../../../../dotfiles/common/theme/spotify.css"},
	} {
		a, errA := os.ReadFile(pair[0])
		b, errB := os.ReadFile(pair[1])
		if errA != nil || errB != nil || string(a) != string(b) {
			t.Errorf("%s is not %s: copy it over, check the change, and run with -update", pair[0], pair[1])
		}
	}
}

func TestLoadRejects(t *testing.T) {
	path := filepath.Join(t.TempDir(), "schemes.toml")
	os.WriteFile(path, []byte("default = \"x\"\n[x]\nmode = \"dim\"\nline = \"#000000\"\n"), 0o644)
	if _, err := Load(path); err == nil {
		t.Fatal("a scheme with mode \"dim\" was taken")
	}
}

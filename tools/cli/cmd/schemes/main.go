// schemes writes every colour scheme of theme/schemes.toml out whole, under
// ~/.config/dotfiles/schemes. `dot switch` runs it; `scheme NAME` then
// changes which one is worn.
package main

import (
	"fmt"
	"os"

	"github.com/seg6/dotfiles/tools/cli/internal/schemes"
)

func main() {
	if len(os.Args) > 1 {
		fmt.Fprintln(os.Stderr, "usage: schemes\n  writes every scheme of $DOTFILES/theme/schemes.toml to ~/.config/dotfiles/schemes")
		os.Exit(2)
	}
	paths, err := schemes.DefaultPaths()
	if err == nil {
		var worn string
		if worn, err = schemes.Write(paths); err == nil {
			fmt.Printf("schemes written; wearing %s\n", worn)
			return
		}
	}
	fmt.Fprintln(os.Stderr, "schemes:", err)
	os.Exit(1)
}

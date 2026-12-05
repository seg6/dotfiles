# What is done to these machines from the command line. `dot` runs these from
# any directory (`dot switch`, `dot add ripgrep`); `just` does in this one.
# Every recipe works on whichever machine runs it.

set shell := ["bash", "-euo", "pipefail", "-c"]

mac := if os() == "macos" { "true" } else { "" }

[private]
default:
    @{{ just_executable() }} --justfile {{ justfile() }} --list --unsorted

# Link the configs into place, rebuild the tools and write the schemes.
[group('machine')]
switch *args:
    dotter deploy -y {{ args }}

# Switch every time a file here changes, until stopped.
[group('machine')]
watch:
    dotter watch -y

# Show what `switch` would change, and change nothing.
[group('machine')]
diff:
    dotter deploy --dry-run

# Packages, services and system files: what `switch` does not cover.
[group('machine')]
bootstrap:
    ./bootstrap

# Move every package forward (Rex too), and the fish plugins and Rust with them.
[group('machine')]
update:
    {{ if mac == "true" { "brew update && brew upgrade && brew bundle --file=packages/Brewfile && tools/install-rex" } else { "paru -Syu" } }}
    fish -lc 'fisher update'
    rustup update

# Drop old package downloads and what nothing needs any more.
[group('machine')]
gc:
    {{ if mac == "true" { "brew cleanup --prune=all && brew autoremove" } else { "paru -Sc --noconfirm && (paru -Qdtq | paru -Rns - || true)" } }}

# Wear a colour scheme, or `next`/`prev`; with none, list them.
[group('machine')]
theme name="list":
    ~/.local/bin/scheme {{ name }}

# Restyle Spotify with the worn scheme. Spotify has to have run once before.
[group('machine')]
spotify:
    #!/usr/bin/env bash
    set -euo pipefail
    spotify=~/.local/share/spotify-launcher/install/usr/share/spotify
    [[ -d $spotify/Apps ]] || { echo "open Spotify once first, then run this again" >&2; exit 1; }
    spicetify config spotify_path "$spotify" prefs_path ~/.config/spotify/prefs \
        current_theme Folio color_scheme Folio inject_css 1 replace_colors 1
    spicetify backup apply

# Add a package and install it. Linux: arch (the repositories) or aur, found
# out when not named, or the machine's own list (workstation). Mac: brew or cask.
[group('packages')]
add name list="":
    #!/usr/bin/env bash
    set -euo pipefail
    list='{{ list }}'
    if {{ if mac == "true" { "true" } else { "false" } }}; then
        kind=${list:-brew}
        [[ $kind == brew || $kind == cask ]] || { echo "on the Mac the lists are: brew cask" >&2; exit 1; }
        if grep -q "^$kind \"\([^\"]*/\)\?{{ name }}\"" packages/Brewfile; then
            echo "{{ name }} is already in packages/Brewfile" >&2; exit 1
        fi
        brew install $([[ $kind == cask ]] && echo --cask) '{{ name }}'
        # After the last line of its kind, so the file keeps its sections.
        awk -v line="$kind \"{{ name }}\"" -v kind="$kind " '
            { lines[NR] = $0; if (index($0, kind) == 1) last = NR }
            END { for (i = 1; i <= NR; i++) { print lines[i]; if (i == last) print line } if (!last) print line }
        ' packages/Brewfile > packages/Brewfile.new
        mv packages/Brewfile.new packages/Brewfile
        echo "added {{ name }} to packages/Brewfile"
        exit 0
    fi
    if hit=$(grep -lx -- '{{ name }}\( *#.*\)\?' packages/*.txt); then
        echo "{{ name }} is already in $hit" >&2; exit 1
    fi
    if [[ -z $list ]]; then
        if pacman -Si '{{ name }}' > /dev/null 2>&1; then list=arch
        elif paru -Sia '{{ name }}' > /dev/null 2>&1; then list=aur
        else echo "neither the repositories nor the AUR have {{ name }}; try: dot search {{ name }}" >&2; exit 1
        fi
    fi
    file=packages/$list.txt
    [[ -f $file ]] || { echo "the lists are: $(basename -s .txt packages/*.txt | tr '\n' ' ')" >&2; exit 1; }
    paru -S --needed '{{ name }}'
    # The comment at the top stays; the names under it stay in order.
    awk '/^#/ && !body { print; next } { body = 1 }' "$file" > "$file.new"
    { grep -v '^#' "$file" | grep -v '^$' || true; echo '{{ name }}'; } | sort >> "$file.new"
    mv "$file.new" "$file"
    echo "added {{ name }} to $file"

# Take a package out of whichever list holds it, and uninstall it.
[group('packages')]
rm name:
    #!/usr/bin/env bash
    set -euo pipefail
    for file in packages/*.txt; do
        if grep -qx -- '{{ name }}\( *#.*\)\?' "$file"; then
            grep -vx -- '{{ name }}\( *#.*\)\?' "$file" > "$file.new" && mv "$file.new" "$file"
            echo "removed {{ name }} from $file"
            paru -Rns '{{ name }}' || echo "it stays installed; nothing else was changed" >&2
            exit 0
        fi
    done
    if grep -q '^\(brew\|cask\) "\([^"]*/\)\?{{ name }}"' packages/Brewfile; then
        kind=$(grep -o '^\(brew\|cask\) "\([^"]*/\)\?{{ name }}"' packages/Brewfile | head -1 | cut -d' ' -f1)
        grep -v '^\(brew\|cask\) "\([^"]*/\)\?{{ name }}"' packages/Brewfile > packages/Brewfile.new
        mv packages/Brewfile.new packages/Brewfile
        echo "removed {{ name }} from packages/Brewfile"
        brew uninstall $([[ $kind == cask ]] && echo --cask) '{{ name }}' || true
        exit 0
    fi
    echo "{{ name }} is in none of the lists." >&2
    exit 1

# Show what the lists hold: all of them, or the one named.
[group('packages')]
ls list="":
    #!/usr/bin/env bash
    set -euo pipefail
    show() {
        printf '\033[1m%s\033[0m (%s)\n' "$1" "$(grep -c . <<< "$2" || true)"
        [[ -z $2 ]] || column -c "${COLUMNS:-100}" <<< "$2" | sed 's/^/  /'
    }
    for file in packages/*.txt; do
        list=$(basename "$file" .txt)
        [[ -z '{{ list }}' || '{{ list }}' == "$list" ]] || continue
        show "$list" "$(sed 's/#.*//; /^ *$/d' "$file")"
    done
    for kind in brew cask; do
        [[ -z '{{ list }}' || '{{ list }}' == "$kind" ]] || continue
        show "$kind" "$(sed -n "s/^$kind \"\([^\"]*\)\".*/\1/p" packages/Brewfile)"
    done

# Say where a package or command comes from: a list, and what installed it.
[group('packages')]
where name:
    #!/usr/bin/env bash
    set -euo pipefail
    found=
    if hits=$(grep -nx -- '{{ name }}\( *#.*\)\?' packages/*.txt); then echo "list     $hits"; found=1; fi
    if hits=$(grep -n '^\(brew\|cask\) "\([^"]*/\)\?{{ name }}"' packages/Brewfile); then echo "list     packages/Brewfile:$hits"; found=1; fi
    if path=$(command -v -- '{{ name }}' 2> /dev/null); then
        if {{ if mac == "true" { "true" } else { "false" } }}; then
            echo "command  $path -> $(realpath "$path")"
        else
            echo "command  $path, from $(pacman -Qoq "$path" 2> /dev/null || echo 'no package')"
        fi
        found=1
    fi
    [[ -n $found ]] || { echo "{{ name }} is not set up here"; exit 1; }

# Look for a package: the repositories and the AUR, or Homebrew.
[group('packages')]
search +query:
    {{ if mac == "true" { "brew search" } else { "paru -Ss" } }} {{ query }}

# Test the tools, lint the scripts, and check dotter can read its config.
[group('repo')]
check:
    cd tools/cli && CGO_ENABLED=0 go vet ./... && CGO_ENABLED=0 go test ./...
    shellcheck bootstrap .dotter/post_deploy.sh tools/macos-defaults tools/install-rex dotfiles/common/bin/* dotfiles/linux/bin/*
    dotter deploy --dry-run -q

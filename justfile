# What is done to these machines from the command line. `dot` runs these from
# any directory (`dot switch`, `dot add ripgrep`); `just` does in this one.
# Every recipe works on whichever machine runs it: the flake picks the host by
# its name.

set shell := ["bash", "-euo", "pipefail", "-c"]

nh := if os() == "macos" { "nh darwin" } else { "nh os" }
lists := "common linux mac casks brews"

[private]
default:
    @{{ just_executable() }} --justfile {{ justfile() }} --list --unsorted

# Build this machine and make it the running one.
[group('machine')]
switch *args:
    {{ nh }} switch . {{ args }}

# Build this machine without switching, and show what would change.
[group('machine')]
build:
    {{ nh }} build .

# Switch until the next boot only, to try something (NixOS).
[group('machine')]
try:
    nh os test .

# Go back to the previous generation.
[group('machine')]
rollback:
    {{ if os() == "macos" { "sudo darwin-rebuild --rollback" } else { "nh os rollback" } }}

# Move the inputs forward: all of them, or the ones named.
[group('machine')]
update *inputs:
    nix flake update {{ inputs }}

# Move every input forward and switch to the result.
[group('machine')]
upgrade:
    {{ nh }} switch --update .

# Delete generations older than two weeks, and what only they used.
[group('machine')]
gc:
    nh clean all --keep-since 14d

# Wear a colour scheme, or `next`/`prev`; with none, list them. No rebuild.
[group('machine')]
theme name="list":
    ~/.local/bin/scheme {{ name }}

# Add a package to a list: common (every home), linux, mac, casks or brews.
[group('packages')]
add name list="common":
    #!/usr/bin/env bash
    set -euo pipefail
    file=nix/packages/{{ list }}.txt
    [[ -f $file ]] || { echo "the lists are: {{ lists }}" >&2; exit 1; }
    if hit=$(grep -lx -- '{{ name }}\( *#.*\)\?' nix/packages/*.txt); then
        echo "{{ name }} is already in $hit" >&2; exit 1
    fi
    case {{ list }} in
        casks | brews) ;;
        *) nix eval --raw --inputs-from . 'nixpkgs#{{ name }}.name' > /dev/null 2>&1 \
            || { echo "nixpkgs has no {{ name }}; try: dot search {{ name }}" >&2; exit 1; } ;;
    esac
    # The comment at the top stays; the names under it stay in order.
    awk 'NR == FNR && /^#/ && !body { print; next } { body = 1 }' "$file" > "$file.new"
    { grep -v '^#' "$file" | grep -v '^$' || true; echo '{{ name }}'; } | sort >> "$file.new"
    mv "$file.new" "$file"
    echo "added {{ name }} to $file; \`dot switch\` to have it"

# Take a package out of whichever list holds it.
[group('packages')]
rm name:
    #!/usr/bin/env bash
    set -euo pipefail
    for file in nix/packages/*.txt; do
        if grep -qx -- '{{ name }}\( *#.*\)\?' "$file"; then
            grep -vx -- '{{ name }}\( *#.*\)\?' "$file" > "$file.new" && mv "$file.new" "$file"
            echo "removed {{ name }} from $file; \`dot switch\` to drop it"
            exit 0
        fi
    done
    echo "{{ name }} is in none of the lists." >&2
    {{ just_executable() }} --justfile {{ justfile() }} where '{{ name }}' >&2 || true
    exit 1

# Show what the lists hold: all of them, or the one named.
[group('packages')]
ls list="":
    #!/usr/bin/env bash
    set -euo pipefail
    for list in {{ if list == "" { lists } else { list } }}; do
        names=$(grep -v '^#' "nix/packages/$list.txt" | grep -v '^$' || true)
        printf '\033[1m%s\033[0m (%s)\n' "$list" "$(grep -c . <<< "$names" || true)"
        [[ -z $names ]] || column -c "${COLUMNS:-100}" <<< "$names" | sed 's/^/  /'
    done

# Say where a package or command comes from: a list, a feature, or nixpkgs.
[group('packages')]
where name:
    #!/usr/bin/env bash
    set -euo pipefail
    found=
    if hits=$(grep -nx -- '{{ name }}\( *#.*\)\?' nix/packages/*.txt); then
        echo "list     $hits"; found=1
    fi
    if hits=$(grep -rnw --include='*.nix' -- '{{ name }}' nix | grep -v '^[^:]*:[0-9]*: *#'); then
        sed 's/^/code     /' <<< "$hits"; found=1
    fi
    if path=$(command -v -- '{{ name }}' 2> /dev/null) && [[ $(realpath "$path") == /nix/store/* ]]; then
        echo "running  $(realpath "$path" | cut -d/ -f4 | cut -d- -f2-)"; found=1
    fi
    if [[ -z $found ]]; then
        echo "{{ name }} is not set up here. What has a command by that name:"
        nix-locate --minimal --no-group --type x --type s --whole-name --at-root '/bin/{{ name }}' | sed 's/^/  /'
    fi

# Look for a package in the release this flake follows.
[group('packages')]
search +query:
    nh search {{ query }}

# Open a shell with packages from the pinned nixpkgs, where `dot` was run.
[group('packages')]
shell +names:
    cd '{{ invocation_directory() }}' && nix shell --inputs-from '{{ justfile_directory() }}' {{ prepend("nixpkgs#", names) }}

# Format every Nix file.
[group('repo')]
fmt:
    nix fmt

# Evaluate every machine, to catch a mistake before switching to it.
[group('repo')]
check:
    #!/usr/bin/env bash
    set -euo pipefail
    for host in $(nix eval --json .#nixosConfigurations --apply builtins.attrNames | jq -r '.[]'); do
        nix eval --raw ".#nixosConfigurations.$host.config.system.build.toplevel.drvPath" > /dev/null && echo "ok  $host"
    done
    # The whole Mac needs the private Quickshell fork; its home does not.
    for host in $(nix eval --json .#darwinConfigurations --apply builtins.attrNames | jq -r '.[]'); do
        nix eval --raw ".#darwinConfigurations.$host.config" \
            --apply 'c: c.home-manager.users.${c.system.primaryUser}.home-files.drvPath' > /dev/null && echo "ok  $host (home)"
    done

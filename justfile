# What is done to these machines from the command line. `just` lists it all.
# Every recipe works on whichever machine runs it: the flake picks the host
# by its name.

set shell := ["bash", "-euo", "pipefail", "-c"]

os := os()

# Where `add` and `rm` put a package, by the name given after it.
lists := '{"all": "nix/home/shell.nix", "linux": "nix/home/linux/desktop.nix", "mac": "nix/home/darwin/shell.nix"}'

[private]
default:
    @{{ just_executable() }} --list --unsorted

# Build this machine and make it the running one.
switch:
    {{ if os == "macos" { "sudo darwin-rebuild switch --flake ." } else { "nh os switch ." } }}

# Build this machine without switching, and show what would change.
build:
    {{ if os == "macos" { "darwin-rebuild build --flake ." } else { "nixos-rebuild build --flake ." } }}
    nix store diff-closures /run/current-system ./result
    rm result

# Switch until the next boot only, to try something (NixOS).
try:
    nh os test .

# Go back to the previous generation.
rollback:
    {{ if os == "macos" { "sudo darwin-rebuild --rollback" } else { "nh os rollback" } }}

# Move the inputs forward: all of them, or the ones named.
update *inputs:
    nix flake update {{ inputs }}

# Look for a package in the nixpkgs this flake is pinned to.
search query:
    nix search --inputs-from . nixpkgs {{ query }}

# Add a package to the home on every machine, or only on `linux` or `mac`.
add package where="all":
    #!/usr/bin/env bash
    set -euo pipefail
    file=$(jq -r --arg w '{{ where }}' '.[$w] // empty' <<< '{{ lists }}')
    [[ -n $file ]] || { echo "where is one of: all, linux, mac" >&2; exit 1; }
    for f in $(jq -r '.[]' <<< '{{ lists }}'); do
        if grep -qxF '    {{ package }}' "$f"; then echo "{{ package }} is already in $f" >&2; exit 1; fi
    done
    name=$(nix eval --raw --inputs-from . 'nixpkgs#{{ package }}.name' 2>/dev/null) \
        || { echo "nixpkgs has no {{ package }}; try: just search {{ package }}" >&2; exit 1; }
    # Into the list in name order, before the first entry that sorts after it.
    awk -v pkg='{{ package }}' '
        !done && /home\.packages = with pkgs; \[ *\];/ { sub(/\[ *\];/, "[\n    " pkg "\n  ];"); print; done = 1; next }
        /home\.packages = with pkgs; \[$/ { inlist = 1; print; next }
        inlist && !done && (/^  \];/ || $1 > pkg) { print "    " pkg; done = 1 }
        inlist && /^  \];/ { inlist = 0 }
        { print }
    ' "$file" > "$file.tmp" && mv "$file.tmp" "$file"
    echo "added $name to $file; \`just switch\` to have it"

# Take a package out of whichever home list holds it.
rm package:
    #!/usr/bin/env bash
    set -euo pipefail
    for f in $(jq -r '.[]' <<< '{{ lists }}'); do
        if grep -qxF '    {{ package }}' "$f"; then
            grep -vxF '    {{ package }}' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
            echo "removed {{ package }} from $f; \`just switch\` to drop it"
            exit 0
        fi
    done
    echo "{{ package }} is in none of the lists" >&2; exit 1

# Format every Nix file.
fmt:
    nix fmt

# Evaluate every machine, to catch a mistake before switching to it.
check:
    #!/usr/bin/env bash
    set -euo pipefail
    for host in $(nix eval --json .#nixosConfigurations --apply builtins.attrNames | jq -r '.[]'); do
        nix eval --raw ".#nixosConfigurations.$host.config.system.build.toplevel.drvPath" > /dev/null && echo "ok  $host"
    done
    for host in $(nix eval --json .#darwinConfigurations --apply builtins.attrNames | jq -r '.[]'); do
        nix eval --raw ".#darwinConfigurations.$host.config.home-manager.users.null.home-files.drvPath" > /dev/null && echo "ok  $host (home)"
    done

# Delete generations older than two weeks, and what only they used.
gc:
    sudo nix-collect-garbage --delete-older-than 14d
    nix-collect-garbage --delete-older-than 14d

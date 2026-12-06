#!/usr/bin/env bash
# Runs after every `dotter deploy` (`dot switch`), from the checkout. dotter
# reads this file as a template, so it holds no double braces.
set -euo pipefail

# The checkout's own tools, built into ~/.local/bin. Go caches what has not
# changed, so this is quick after the first time.
for tool in ws schemes; do
    (cd tools/cli && CGO_ENABLED=0 go build -trimpath -o "$HOME/.local/bin/$tool" "./cmd/$tool")
done

# Every colour scheme written out, and the links into the worn one.
DOTFILES=$PWD "$HOME/.local/bin/schemes"

if [[ $(uname -s) == Linux ]]; then
    systemctl --user daemon-reload || true
fi

# The private work checkout, beside this one when the machine has it: its
# installer links its files into the home (git's `local` include, SSH hosts,
# scripts); a file added or taken away there is followed here.
work=${DOTFILES_WORK:-$HOME/workspace/personal/dotfiles-work}
if [[ -x $work/install ]]; then
    "$work/install"
fi

#!/usr/bin/env bash
# dotter reads this file as a template, so it holds no double braces.
set -euo pipefail

for tool in ws schemes; do
    (cd tools/cli && CGO_ENABLED=0 go build -trimpath -o "$HOME/.local/bin/$tool" "./cmd/$tool")
done

DOTFILES=$PWD "$HOME/.local/bin/schemes"

if [[ $(uname -s) == Linux ]]; then
    systemctl --user daemon-reload || true
fi

work=${DOTFILES_WORK:-$HOME/workspace/personal/dotfiles-work}
if [[ -x $work/install ]]; then
    "$work/install"
fi

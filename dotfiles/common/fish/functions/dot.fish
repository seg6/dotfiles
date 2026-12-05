# The justfile of the dotfiles checkout, from any directory: `dot switch`,
# `dot add ripgrep`, `dot where hx`. Plain `dot` lists what there is.
function dot --description 'Run a recipe from the dotfiles justfile'
    set -l root $DOTFILES
    test -n "$root"; or set root ~/workspace/personal/dotfiles
    just --justfile $root/justfile --working-directory $root $argv
end

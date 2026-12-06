function dot --description 'Run a recipe from the dotfiles justfile'
    set -l root $DOTFILES
    test -n "$root"; or set root ~/workspace/personal/dotfiles
    just --justfile $root/justfile --working-directory $root $argv
end

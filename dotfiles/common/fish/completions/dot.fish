function __dot_root
    if set -q DOTFILES
        echo $DOTFILES
    else
        echo ~/workspace/personal/dotfiles
    end
end

function __dot_recipes
    just --justfile (__dot_root)/justfile --list --list-heading '' --list-prefix '' 2>/dev/null \
        | string match -rv '^\[' \
        | string replace -r '^(\S+)[^#]*(?:#\s*(.*))?$' '$1\t$2'
end

function __dot_listed
    begin
        string replace -r '\s*#.*' '' <(__dot_root)/packages/*.txt
        string replace -rf '^(?:brew|cask) "(?:[^"]*/)?([^"]+)".*' '$1' <(__dot_root)/packages/Brewfile
    end | string match -rv '^$'
end

complete -c dot -f
complete -c dot -n __fish_use_subcommand -a '(__dot_recipes)'
complete -c dot -n '__fish_seen_subcommand_from rm where' -a '(__dot_listed)'
complete -c dot -n '__fish_seen_subcommand_from ls' -a 'arch aur workstation brew cask'
complete -c dot -n '__fish_seen_subcommand_from add; and test (count (commandline -opc)) -eq 3' -a 'arch aur workstation brew cask'

if test -x /opt/homebrew/bin/brew
    /opt/homebrew/bin/brew shellenv | source
    # Homebrew keeps rustup out of its bin, so as not to clash with its rust.
    fish_add_path -g /opt/homebrew/opt/rustup/bin
end
fish_add_path -g ~/.local/bin ~/.cargo/bin

set -gx EDITOR hx
set -q DOTFILES; or set -gx DOTFILES ~/workspace/personal/dotfiles
set -gx FZF_DEFAULT_OPTS_FILE ~/.config/dotfiles/current/fzf
switch (uname)
    case Darwin
        set -gx SSH_AUTH_SOCK ~/Library/Group\ Containers/2BUA8C4S2C.com.1password/t/agent.sock
    case '*'
        set -gx SSH_AUTH_SOCK ~/.1password/agent.sock
        set -gx DOCKER_HOST unix://$XDG_RUNTIME_DIR/docker.sock
        # What runs other people's build code goes through jail; `command
        # cargo` gets the bare one.
        if status is-interactive; and command -q jail
            for tool in cargo go npm npx pnpm bun bunx
                function $tool --inherit-variable tool
                    jail $tool $argv
                end
            end
        end
end

if status is-interactive
    # nvm.fish activates $nvm_default_version in every new shell. A universal
    # variable, set once, lets each machine change it.
    set -q nvm_default_version; or set -U nvm_default_version 26

    function __scheme_colours --on-variable dotfiles_scheme
        set -l file ~/.config/dotfiles/current/fish
        test -r $file; and source $file
    end
    __scheme_colours

    set fish_cursor_default block
    set fish_cursor_insert block

    fish_vi_key_bindings

    if command -q eza
        alias ls 'eza'
        alias ll 'eza -la --git'
        alias la 'eza -a'
        alias tree 'eza --tree'
    end

    if command -q git
        abbr -a g git
        abbr -a gs 'git status --short --branch'
        abbr -a gd 'git diff'
        abbr -a gds 'git diff --staged'
        abbr -a ga 'git add'
        abbr -a gaa 'git add --all'
        abbr -a gc 'git commit -s'
        abbr -a gca 'git commit -s --amend'
        abbr -a gp 'git push'
        abbr -a gpf 'git push --force-with-lease'
        abbr -a gl 'git log --oneline --decorate --graph --all'
        abbr -a gb 'git branch'
        abbr -a gsw 'git switch'
        abbr -a grb 'git rebase'
        abbr -a gri 'git rebase -i'
        abbr -a grc 'git rebase --continue'
        abbr -a gra 'git rebase --abort'
        abbr -a lg lazygit
    end
end

function fish_user_key_bindings
    bind -M insert \es 'ws; commandline -f repaint'
    bind \es 'ws; commandline -f repaint'
end

if command -q direnv
    direnv hook fish | source
end

if command -q zoxide
    zoxide init fish | source
end

set -gx ZVM_INSTALL "$HOME/.zvm/self"
if test -d "$ZVM_INSTALL"
    set -gx PATH $PATH "$HOME/.zvm/bin"
    set -gx PATH $PATH "$ZVM_INSTALL"
end


# Added by Antigravity CLI installer
set -gx PATH "/home/null/.local/bin" $PATH

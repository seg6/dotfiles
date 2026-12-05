function fish_prompt
    set -l last_status $status
    set -l dir (basename $PWD)

    echo -n " "

    if test $last_status -ne 0
        __prompt_part status red "×$last_status"
        echo -n " "
    end

    if set -q SSH_CONNECTION; or set -q SSH_TTY
        __prompt_part ssh cyan "ssh:"(prompt_hostname)
        echo -n " "
    end

    __prompt_part dir normal "$dir"

    if command -q git; and git rev-parse --is-inside-work-tree >/dev/null 2>&1
        set -l branch (git branch --show-current 2>/dev/null)
        if test -z "$branch"
            set branch (git rev-parse --short HEAD 2>/dev/null)
        end

        set -l dirty ""
        if test -n "$(git status --porcelain --ignore-submodules=dirty --untracked-files=normal 2>/dev/null)"
            set dirty "*"
        end

        echo -n " "
        __prompt_part branch brblack "$branch$dirty"
    end

    echo -n " "
    switch $fish_bind_mode
        case insert
            __prompt_part mode_insert magenta "▄▀"
        case '*'
            __prompt_part mode_normal magenta "▀▄"
    end
    echo -n " "

    set_color normal
end

# One part of the prompt. A tinted scheme sets fish_prompt_mark_<part> to the
# colours of a marker stroke, and the part is written on it, a cell wider each
# side; otherwise it is written plain, in the colour given.
function __prompt_part --argument-names part plain text
    set -l mark fish_prompt_mark_$part
    if set -q $mark
        set_color $$mark
        echo -n " $text "
        set_color normal
    else
        set_color $plain
        echo -n "$text"
    end
end

# `clone OWNER/REPO` clones from GitHub through the `seg6` SSH host. Another
# config can add prefixes of its own to clone_prefixes, as pairs of a prefix
# and where its repositories are: with `work host:Org` there, `clone work/REPO`
# clones host:Org/REPO.
function clone --description "Clone a git repository"
    if test (count $argv) -lt 1
        echo "usage: clone OWNER/REPO [git-clone-options]" >&2
        return 2
    end

    set -l source seg6:$argv[1]
    set -l parts (string split -m 1 / -- $argv[1])
    if test (count $parts) -eq 2
        # Only a prefix counts, never a place: they sit at odd positions.
        set -l at (contains -i -- $parts[1] $clone_prefixes)
        if test -n "$at"; and test (math $at % 2) -eq 1
            set source $clone_prefixes[(math $at + 1)]/$parts[2]
        end
    end
    git clone $source $argv[2..-1]
end

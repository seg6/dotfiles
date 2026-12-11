function sudo --description "Run a command as root through run0, which asks with the desktop's polkit agent"
    # Options run0 has no match for go to the real sudo, as does any machine
    # without run0.
    set --local plain true
    set --local args $argv
    while set --query args[1]
        switch $args[1]
            case -u --user
                set --erase args[1..2]
            case '-*'
                set plain false
                break
            case '*'
                break
        end
    end
    if test $plain = true; and command --query run0
        run0 --background= $argv
    else
        command sudo $argv
    end
end

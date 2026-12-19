-- Linux in Underlay, on a Mac laptop. The panel is high-density, so the
-- scale is the one Hyprland works out, and the pointer is the Mac's trackpad.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.config({
    input = {
        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            clickfinger_behavior = true,
            disable_while_typing = true,
        },
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

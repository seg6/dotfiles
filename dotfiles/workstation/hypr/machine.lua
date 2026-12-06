-- The panel is wide-gamut with no sRGB mode; its EDID primaries map sRGB onto it.
hl.monitor({ output = "DP-1", mode = "2560x1440@164.958", position = "0x0", scale = 1, cm = "edid", bitdepth = 10 })

-- The TV is off unless asked for (super F12). Its state lives where a reboot
-- clears it, so the desk always starts on the monitor alone.
local flag = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr-tv"
local function wanted()
    local file = io.open(flag, "r")
    if file then
        file:close()
        return true
    end
    return false
end
hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "auto-right", scale = 1, disabled = not wanted() })

hl.bind("SUPER + F12", function()
    if wanted() then
        os.remove(flag)
    else
        local file = io.open(flag, "w")
        if file then
            file:close()
        end
    end
    hl.dispatch(hl.dsp.reload_config())
end)

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("XCURSOR_SIZE", "24")

-- Paint Folio's paper before the first shell surface arrives.
local function paper()
    local file = io.open("/var/lib/folio-greeter/colors.json", "r")
    if not file then return "rgb(1e1b18)" end
    local colors = file:read(4096) or ""
    file:close()
    local hex = colors:match('"bg"%s*:%s*"#(%x%x%x%x%x%x)"')
    return "rgb(" .. (hex or "1e1b18") .. ")"
end

hl.config({
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        background_color = paper(),
        vrr = 0,
    },
    render = { cm_auto_hdr = 0, direct_scanout = 0 },
    animations = { enabled = false },
    cursor = { inactive_timeout = 3 },
})

hl.on("hyprland.start", function()
    hl.exec_cmd([[/usr/bin/qs -p /usr/local/share/folio-greeter; /usr/bin/hyprctl eval 'hl.dispatch(hl.dsp.exit())']])
end)

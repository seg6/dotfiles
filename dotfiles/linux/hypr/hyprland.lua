-- Hyprland, as Sway was: the same keys, gaps, borders and rules. uwsm starts
-- it (ly's "Hyprland (uwsm-managed)"), and with it graphical-session.target,
-- which the shell and the rest of the session hang on.

local mod = "SUPER"
local term = "kitty"
local menu = "desktop-menu"
local browser = "flatpak run app.ilo.browser"

-- Started from here, but in units of their own, so restarting Hyprland's
-- config does not take them down.
local function app(command)
    return "uwsm app -- " .. command
end

hl.on("hyprland.start", function()
    hl.exec_cmd("uwsm finalize HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP")
    hl.exec_cmd(app("wl-paste --watch cliphist store"))
    -- What was copied stays copied when the window it came from closes.
    hl.exec_cmd(app("wl-clip-persist --clipboard regular"))
    hl.exec_cmd(app("nm-applet"))
    hl.exec_cmd(app("blueman-applet"))
    hl.exec_cmd(app("pasystray"))
    hl.exec_cmd(app("polkit-agent"))
end)

---------------------------------------------------------------- outputs

-- Any screen at its best; a machine names its own in machine.lua.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

---------------------------------------------------------------- permissions

-- Only these may read the screen: the region and window shots, the colour
-- picker, the window recorder, and the portal, which asks before any
-- application shares the screen. Anything else that tries is asked about
-- first, and no plugin loads. Read once, when Hyprland starts.
hl.config({ ecosystem = { enforce_permissions = true } })
for _, binary in ipairs({ "/usr/bin/grim", "/usr/bin/hyprpicker", "/usr/bin/wf-recorder", "/usr/lib/xdg-desktop-portal-hyprland" }) do
    hl.permission({ binary = "^" .. binary .. "$", type = "screencopy", mode = "allow" })
end
hl.permission({ binary = ".*", type = "plugin", mode = "deny" })

---------------------------------------------------------------- look

hl.config({
    general = {
        -- 12 between windows (each side keeps 6), and at the edges the same 12
        -- inside 36 more at the left and right.
        gaps_in = 6,
        gaps_out = { top = 12, right = 48, bottom = 12, left = 48 },
        border_size = 1,
        layout = "dwindle",
        resize_on_border = false,
        -- Only where a game asks for it (the rules below), as Sway's output did.
        allow_tearing = true,
    },
    decoration = {
        -- The shell's focus ring follows the same radius (Desktop.qml).
        rounding = 10,
        rounding_power = 2,
        dim_inactive = true,
        dim_strength = 0.22,
        dim_special = 0,
        shadow = {
            enabled = true,
            range = 18,
            render_power = 3,
            offset = { 0, 4 },
        },
        blur = { enabled = false },
    },
    animations = { enabled = true },
    dwindle = {
        preserve_split = true,
        -- A new window opens to the right of, or below, the one in focus,
        -- wherever the pointer is.
        force_split = 2,
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        -- Variable refresh only while a game or video is fullscreen.
        vrr = 2,
        focus_on_activate = true,
        enable_anr_dialog = false,
        -- A picture or video opened from a terminal takes the terminal's
        -- place, and gives it back when it closes.
        enable_swallow = true,
        swallow_regex = "^kitty$",
    },
    binds = {
        workspace_back_and_forth = true,
    },
    cursor = {
        -- The pointer stays where it is when the keyboard moves focus.
        no_warps = true,
    },
    ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
    },
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },
})

-- Quick, and never floaty. Windows open from a little smaller and leave the
-- same way; desks slide past, the next in from its side, fading as they go.
-- The slide is over before the shell's ring has gathered round the window on
-- the new desk (it takes a third of a second to show), so they never part.
-- Moves stay short, as the ring flies straight to where a window ends up.
-- The shell's own surfaces stay still (the layer rule below).
hl.curve("out", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("in", { type = "bezier", points = { { 0.55, 0 }, { 1, 0.45 } } })
hl.animation({ leaf = "global", enabled = true, speed = 2, bezier = "out" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.2, bezier = "out", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.2, bezier = "in", style = "popin 90%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 1.6, bezier = "out" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.6, bezier = "out" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.2, bezier = "in" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 2, bezier = "out" })
hl.animation({ leaf = "border", enabled = false })
hl.animation({ leaf = "layers", enabled = false })
hl.animation({ leaf = "fadeLayers", enabled = false })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.5, bezier = "out", style = "slidefade 20%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2, bezier = "out", style = "slidefadevert 12%" })

-- The shell is drawn as it is, without the compositor's say.
hl.layer_rule({ name = "folio", match = { namespace = "^folio" }, no_anim = true })

---------------------------------------------------------------- input

hl.config({
    input = {
        kb_layout = "us",
        repeat_delay = 300,
        repeat_rate = 50,
        accel_profile = "flat",
        sensitivity = 0,
        -- Focus goes where you click, not where the pointer passes.
        follow_mouse = 0,
    },
})

---------------------------------------------------------------- keys

local function bind(keys, dispatcher, options)
    hl.bind(keys, dispatcher, options)
end
local function exec(keys, command, options)
    bind(keys, hl.dsp.exec_cmd(command), options)
end

for i = 1, 10 do
    local key = tostring(i % 10)
    bind(mod .. " + " .. key, hl.dsp.focus({ workspace = tostring(i) }))
    bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = tostring(i) }))
end

local directions = { h = "left", j = "down", k = "up", l = "right" }
for key, direction in pairs(directions) do
    bind(mod .. " + " .. key, hl.dsp.focus({ direction = direction }))
    bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = direction }))
end

bind(mod .. " + SHIFT + minus", hl.dsp.window.move({ workspace = "special:scratch", follow = false }))
bind(mod .. " + minus", hl.dsp.workspace.toggle_special("scratch"))

-- Where the next window opens: beside this one, or under it.
bind(mod .. " + b", hl.dsp.layout("preselect r"))
bind(mod .. " + v", hl.dsp.layout("preselect d"))
bind(mod .. " + f", hl.dsp.window.fullscreen())
bind(mod .. " + SHIFT + space", hl.dsp.window.float({ action = "toggle" }))
bind(mod .. " + c", hl.dsp.window.center())
bind(mod .. " + q", hl.dsp.window.close())

bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.define_submap("resize", function()
    local steps = { h = { -10, 0 }, j = { 0, 10 }, k = { 0, -10 }, l = { 10, 0 } }
    for key, step in pairs(steps) do
        bind(key, hl.dsp.window.resize({ x = step[1], y = step[2], relative = true }), { repeating = true })
        bind("SHIFT + " .. key, hl.dsp.window.resize({ x = step[1] / 5, y = step[2] / 5, relative = true }), { repeating = true })
    end
    bind("Return", hl.dsp.submap("reset"))
    bind("Escape", hl.dsp.submap("reset"))
    bind(mod .. " + r", hl.dsp.submap("reset"))
end)
bind(mod .. " + r", hl.dsp.submap("resize"))

-- Tabs back and forth in whatever has them, by the keys of the editor.
exec("ALT + SHIFT + h", "wtype -M alt -M shift -k Left -m shift -m alt")
exec("ALT + SHIFT + j", "wtype -M ctrl -k Tab -m ctrl")
exec("ALT + SHIFT + k", "wtype -M ctrl -M shift -k Tab -m shift -m ctrl")
exec("ALT + SHIFT + l", "wtype -M alt -M shift -k Right -m shift -m alt")

exec(mod .. " + Return", app(term))
exec(mod .. " + space", menu)
exec(mod .. " + SHIFT + f", app(browser))
exec("CTRL + SHIFT + space", "1password --quick-access")
exec(mod .. " + SHIFT + v", "desktop-menu clipboard")
exec(mod .. " + Tab", "desktop-menu launcher")
exec(mod .. " + grave", "desktop-menu view next")
exec(mod .. " + SHIFT + grave", "desktop-menu view prev")
exec(mod .. " + slash", "desktop-menu keys")
exec(mod .. " + t", "scheme next")
exec(mod .. " + SHIFT + t", "desktop-menu colour")

-- A screenshot of a region straight to the folder; with shift, into Satty
-- first, to mark it up, save it there or copy it.
local shots = "$HOME/pictures/screenshots"
exec(mod .. " + s", "sh -c 'mkdir -p \"" .. shots .. "\" && grim -g \"$(slurp)\" \"" .. shots .. "/$(date +%Y%m%d_%H%M%S).png\"'")
exec(mod .. " + SHIFT + s", "sh -c 'mkdir -p \"" .. shots .. "\" && grim -g \"$(slurp)\" - | satty --filename -'")
-- A colour from anywhere on the screen, copied as hex.
exec(mod .. " + p", "hyprpicker --autocopy --format=hex")

-- Hex, the dictation: hold F9 and speak; when F9 comes up, what was said is
-- typed where the cursor is. F9 has no modifier, so none is held into the
-- paste, and the bind does not repeat, or holding it would start the
-- dictation over and over. super F9 throws the take away.
exec("F9", "hex dictation start")
exec("F9", "hex dictation stop", { release = true })
exec(mod .. " + F9", "hex dictation cancel")

exec(mod .. " + Escape", "desktop-menu lock")
exec(mod .. " + SHIFT + e", "sh -c '[ \"$(hyprland-dialog --title Hyprland --text \"Leave the session?\" --buttons \"Leave;Stay\")\" = Leave ] && uwsm stop'")
bind(mod .. " + SHIFT + c", hl.dsp.reload_config())

exec("XF86AudioRaiseVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+", { locked = true, repeating = true })
exec("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", { locked = true, repeating = true })
exec("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", { locked = true })
exec("XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", { locked = true })
exec("XF86AudioPlay", "playerctl play-pause", { locked = true })
exec("XF86AudioNext", "playerctl next", { locked = true })
exec("XF86AudioPrev", "playerctl previous", { locked = true })
exec("XF86AudioStop", "playerctl stop", { locked = true })
-- The screen brighter or darker: the brightness keys, or super ] and [ on a
-- keyboard without them.
exec("XF86MonBrightnessUp", "brightness up", { locked = true, repeating = true })
exec("XF86MonBrightnessDown", "brightness down", { locked = true, repeating = true })
exec(mod .. " + bracketright", "brightness up", { repeating = true })
exec(mod .. " + bracketleft", "brightness down", { repeating = true })

---------------------------------------------------------------- windows

local floating = {
    { class = "^pavucontrol$" },
    { class = "^blueman-manager$" },
    { class = "^thunar$", title = "^File Operation Progress$" },
    { modal = true },
    { class = "^anomaly\\.hex$" },
    { class = "^com\\.gabm\\.satty$" },
    { class = "^hyprland-dialog$" },
    { class = "^file-chooser$" },
}
for i, match in ipairs(floating) do
    hl.window_rule({ name = "float-" .. i, match = match, float = true })
end
hl.window_rule({ name = "file-chooser", match = { class = "^file-chooser$" }, size = "1400 800", center = true })
hl.window_rule({ name = "localsend", match = { class = "^LocalSend$" }, float = true, size = "800 600" })
hl.window_rule({ name = "scrcpy", match = { class = "^scrcpy$" }, float = true, move = "monitor_w-window_w-48 72" })

-- Nothing goes idle under a fullscreen window.
hl.window_rule({ name = "idle", match = { class = ".*" }, idle_inhibit = "fullscreen" })

-- Games may tear, for the lowest latency: Steam's, by their class, and
-- anything that says it is a game.
hl.window_rule({ name = "steam-games", match = { class = "^steam_app_.*" }, immediate = true })
hl.window_rule({ name = "games", match = { content = "game" }, immediate = true })

-- Ignore maximize requests: the layout decides.
hl.window_rule({ name = "no-maximize", match = { class = ".*" }, suppress_event = "maximize" })

---------------------------------------------------------------- the rest

-- The scheme's colours (schemes links it), the shell's face, and the
-- machine's own lines: each may be missing.
for _, name in ipairs({ "theme", "face", "machine" }) do
    pcall(require, name)
end

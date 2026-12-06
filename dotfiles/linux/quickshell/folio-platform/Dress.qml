pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: dress
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    // What each face asks for. `hypr` is Lua written to hypr/face.lua, which
    // hyprland.lua requires; a reload puts every setting back to what the
    // config and the face say, the windows and desks already there included.
    // `sway` is written to the file the Sway config includes, and `after` sent
    // once its reload is done, for the windows and desks that already exist,
    // one command a line. `terminal` is a kitty theme laid over the terminal's
    // own colours, or empty for none. Folio is what the configs themselves
    // say, so it only has to undo what another face did. The files are the
    // shell's own to write: the configs include them, and nothing else puts
    // them there.
    readonly property var asks: ({
            folio: {
                hypr: [],
                sway: [],
                after: ["gaps outer all set 0", "gaps bottom all set 0", "gaps left all set 36", "gaps right all set 36", "gaps inner all set 12", "[tiling] border pixel 1", "[floating] border pixel 1", "[tiling] dim_inactive 0.22", "[floating] dim_inactive 0.22"],
                terminal: ""
            }
        })
    function lines(list): string {
        return list.length ? list.join("\n") + "\n" : "";
    }
    function wear(face: string): void {
        const ask = asks[face];
        if (!ask)
            return;
        const term = 'printf %s "$2" > "$1"; pkill -USR1 -x kitty; ';
        if (Desktop.hyprland) {
            const hypr = 'printf "%s" "$4" > "$3"; hyprctl -q reload config-only';
            run.command = ["sh", "-c", term + hypr, "dress", config + "/kitty/face.conf", ask.terminal, config + "/hypr/face.lua", lines(ask.hypr)];
        } else {
            const sway = 'printf "%s" "$4" > "$3"; swaymsg -q reload; sleep 0.4; printf "%s\\n" "$5" | while IFS= read -r line; do swaymsg -q "$line"; done';
            run.command = ["sh", "-c", term + sway, "dress", config + "/kitty/face.conf", ask.terminal, config + "/sway/face", lines(ask.sway), ask.after.join("\n")];
        }
        run.running = true;
    }
    property Process run: Process {
        stdout: StdioCollector {}
        // Gaps moved every window, and nothing says so by itself.
        onExited: Desktop.refresh()
    }
}

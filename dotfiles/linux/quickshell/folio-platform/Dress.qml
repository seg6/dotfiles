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
    // `terminal` is a kitty theme laid over the terminal's own colours, or
    // empty for none. Folio is what the configs themselves say. Both files are
    // the shell's own to write: the configs include them, and nothing else
    // puts them there.
    readonly property var asks: ({
            folio: {
                hypr: [],
                terminal: ""
            }
        })
    function wear(face: string): void {
        const ask = asks[face];
        if (!ask)
            return;
        const term = 'printf %s "$2" > "$1"; pkill -USR1 -x kitty; ';
        const hypr = 'printf "%s" "$4" > "$3"; hyprctl -q reload config-only';
        run.command = ["sh", "-c", term + hypr, "dress", config + "/kitty/face.conf", ask.terminal, config + "/hypr/face.lua", ask.hypr.length ? ask.hypr.join("\n") + "\n" : ""];
        run.running = true;
    }
    property Process run: Process {
        stdout: StdioCollector {}
        // Gaps moved every window, and nothing says so by itself.
        onExited: Desktop.refresh()
    }
}

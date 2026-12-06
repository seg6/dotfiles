pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: dress
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    // Both files are the shell's own to write; the configs include them.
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

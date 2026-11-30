pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: dress
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property var asks: ({
            folio: {
                terminal: ""
            }
        })
    function wear(face: string): void {
        const ask = asks[face];
        if (!ask)
            return;
        const kitty = config + "/kitty/current-theme.conf";
        const kept = config + "/kitty/current-theme.own.conf";
        const term = ask.terminal ? '[ -f "$2" ] || cp "$1" "$2"; printf %s "$3" > "$1"' : '[ -f "$2" ] && mv "$2" "$1"';
        run.command = ["sh", "-c", term + "; pkill -USR1 -x kitty", "dress", kitty, kept, ask.terminal];
        run.running = true;
    }
    property Process run: Process {
        stdout: StdioCollector {}
    }
}

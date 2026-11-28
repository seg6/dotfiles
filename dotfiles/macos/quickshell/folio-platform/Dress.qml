pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the rest of the desktop wears to match the shell's face. Here that is
// the terminal's colours; AeroSpace's gaps stay as its own file has them.
QtObject {
    id: dress
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    // What each face asks for: `terminal` is a kitty theme, or empty to give
    // the terminal its own colours back.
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
        // The terminal's own colours are kept beside the file the first time they are replaced.
        const term = ask.terminal ? '[ -f "$2" ] || cp "$1" "$2"; printf %s "$3" > "$1"' : '[ -f "$2" ] && mv "$2" "$1"';
        run.command = ["sh", "-c", term + "; pkill -USR1 -x kitty", "dress", kitty, kept, ask.terminal];
        run.running = true;
    }
    property Process run: Process {
        stdout: StdioCollector {}
    }
}

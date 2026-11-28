pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the rest of the desktop wears to match the shell's face: Sway's frames
// and gaps, and the terminal's colours. Sway reads its share from a file its
// config includes, so it holds through a reload or a new session.
QtObject {
    id: dress
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    // What each face asks for. `sway` is written to the included file; `after`
    // is sent once the reload is done, for the windows and desks that already
    // exist, one command a line; `terminal` is a kitty theme, or empty to give
    // the terminal its own colours back. Folio is what the configs themselves
    // say, so it only has to undo what another face did.
    readonly property var asks: ({
            folio: {
                sway: [],
                after: ["gaps outer all set 0", "gaps bottom all set 0", "gaps left all set 36", "gaps right all set 36", "gaps inner all set 12", "[tiling] border pixel 1", "[floating] border pixel 1", "[tiling] dim_inactive 0.22", "[floating] dim_inactive 0.22"],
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
        const sway = 'printf "%s" "$5" > "$4"; swaymsg -q reload; sleep 0.4; printf "%s\\n" "$6" | while IFS= read -r line; do swaymsg -q "$line"; done';
        run.command = ["sh", "-c", term + "; pkill -USR1 -x kitty; " + sway, "dress", kitty, kept, ask.terminal, config + "/sway/face", ask.sway.length ? ask.sway.join("\n") + "\n" : "", ask.after.join("\n")];
        run.running = true;
    }
    property Process run: Process {
        stdout: StdioCollector {}
        // Gaps moved every window, and Sway says nothing of that by itself.
        onExited: Desktop.refresh()
    }
}

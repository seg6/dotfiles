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
        run.command = ["sh", "-c", 'printf %s "$2" > "$1"; pkill -USR1 -x kitty', "dress", config + "/kitty/face.conf", ask.terminal];
        run.running = true;
    }
    property Process run: Process {
        stdout: StdioCollector {}
    }
}

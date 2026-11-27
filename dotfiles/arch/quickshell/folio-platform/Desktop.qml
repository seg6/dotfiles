pragma Singleton
import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io
import ".."
import "../Logic.js" as Logic

// The desktop as Sway reports it.
DeskState {
    id: desktop
    // Each has a name, the monitor it is on, and whether it is active or urgent.
    readonly property var workspaces: I3.workspaces.values
    readonly property string focusedOutput: I3.focusedMonitor?.name ?? ""
    function goTo(desk: string): void {
        I3.dispatch("workspace " + JSON.stringify(desk));
    }
    function focus(window): void {
        I3.dispatch("[con_id=" + window.id + "] focus");
    }
    // Moves every window of one desk onto another.
    function merge(from: string, onto: string): void {
        I3.dispatch('[workspace="^' + from + '$"] move container to workspace ' + onto);
    }
    property bool pending: false
    function refresh(): void {
        pending = true;
        debounce.restart();
    }
    property Timer debounce: Timer {
        interval: 40
        onTriggered: {
            if (!query.running) {
                desktop.pending = false;
                query.running = true;
            }
        }
    }
    property Process query: Process {
        command: ["swaymsg", "-r", "-t", "get_tree"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const tree = JSON.parse(text);
                    desktop.windows = Logic.windows(tree);
                    desktop.showing = Logic.showing(tree);
                    desktop.inFocus = Logic.focusedWindow(tree);
                    desktop.settle();
                    const frames = Logic.frameUpdates(tree);
                    if (frames.length > 0 && !framer.running) {
                        framer.command = ["swaymsg", frames.join("; ")];
                        framer.running = true;
                    }
                } catch (error) {
                    console.warn("Folio window list:", error);
                }
            }
        }
        onExited: {
            if (desktop.pending)
                desktop.debounce.restart();
        }
    }
    property Process framer: Process {
        stdout: StdioCollector {}
    }
    property Process events: Process {
        command: ["swaymsg", "-m", "-r", "-t", "subscribe", '["window","workspace","output"]']
        running: true
        stdout: SplitParser {
            onRead: desktop.refresh()
        }
    }
    property Timer reconnect: Timer {
        interval: 1000
        running: !desktop.events.running
        repeat: true
        onTriggered: desktop.events.running = true
    }
    Component.onCompleted: refresh()
}

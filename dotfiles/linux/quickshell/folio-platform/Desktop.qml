pragma Singleton
import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io
import ".."
import "../Logic.js" as Logic

DeskState {
    id: desktop
    readonly property var workspaces: I3.workspaces.values
    readonly property string focusedOutput: I3.focusedMonitor?.name ?? ""
    function goTo(desk: string): void {
        I3.dispatch("workspace " + JSON.stringify(desk));
    }
    function focus(window): void {
        I3.dispatch("[con_id=" + window.id + "] focus");
    }
    function merge(from: string, onto: string): void {
        I3.dispatch('[workspace="^' + from + '$"] move container to workspace ' + onto);
    }
    property bool asking: false
    property bool pending: false
    function refresh(): void {
        if (!ipc.connected)
            return;
        if (asking) {
            pending = true;
            return;
        }
        asking = true;
        pending = false;
        // A reply only reaches the parser once the next one starts, so the tree
        // is followed by a version request whose reply is thrown away.
        ipc.write("i3-ipc\0\0\0\0\u0004\0\0\0i3-ipc\0\0\0\0\u0007\0\0\0");
        ipc.flush();
    }
    function kind(message: string): int {
        for (const type of [4, 7]) {
            const at = message.indexOf(String.fromCharCode(type) + "\0\0\0");
            if (at >= 0 && at <= 4)
                return type;
        }
        return 0;
    }
    property string message: ""
    // The last tree that was read through, and the one being read now.
    property string lastText: ""
    property string reading: ""
    function heard(data: string): void {
        // A window title can contain "i3-ipc"; then the tree continues.
        if (kind(data) === 0) {
            if (!message)
                return;
            message += "i3-ipc" + data;
        } else {
            if (message)
                answered(null);
            message = kind(data) === 4 ? data : "";
        }
        if (!message)
            return;
        const text = message.slice(message.indexOf("\u0004\0\0\0") + 4);
        // Most answers are the one before, word for word: nothing moved.
        if (text === lastText) {
            message = "";
            answered(null);
            return;
        }
        let tree;
        try {
            tree = JSON.parse(text);
        } catch (_) {
            return;
        }
        message = "";
        reading = text;
        answered(tree);
    }
    function answered(tree): void {
        if (tree) {
            try {
                lastText = read(tree) ? reading : "";
            } catch (error) {
                lastText = "";
                console.warn("Folio window list:", error);
            }
        }
        asking = false;
        if (pending)
            refresh();
    }
    // Whether the tree was dealt with in full, so the same one need not be read again.
    function read(tree): bool {
        const windows = Logic.windows(tree), showing = Logic.showing(tree), inFocus = Logic.focusedWindow(tree);
        if (!same(windows, desktop.windows))
            desktop.windows = windows;
        if (!same(showing, desktop.showing))
            desktop.showing = showing;
        if (!same(inFocus, desktop.inFocus)) {
            desktop.inFocus = inFocus;
            calm.restart();
        }
        settle();
        const frames = Logic.frameUpdates(tree);
        if (frames.length === 0)
            return true;
        if (!framer.running) {
            framer.command = ["swaymsg", frames.join("; ")];
            framer.running = true;
        }
        return false;
    }
    property Socket ipc: Socket {
        path: Quickshell.env("SWAYSOCK")
        connected: true
        onConnectedChanged: {
            desktop.asking = false;
            desktop.message = "";
            desktop.lastText = "";
            if (connected)
                desktop.refresh();
        }
        parser: SplitParser {
            splitMarker: "i3-ipc"
            onRead: data => desktop.heard(data)
        }
    }
    property Timer redial: Timer {
        interval: 1000
        running: !desktop.ipc.connected
        repeat: true
        onTriggered: desktop.ipc.connected = true
    }
    property Process framer: Process {
        stdout: StdioCollector {}
    }
    function same(a, b): bool {
        return JSON.stringify(a) === JSON.stringify(b);
    }
    // Sway sends no event when a window is resized, dragged or re-split, so the tree is polled.
    property Timer calm: Timer {
        interval: 1000
    }
    property Timer watch: Timer {
        interval: desktop.calm.running ? 16 : 100
        running: desktop.inFocus !== null && !ShellState.locked
        repeat: true
        onTriggered: desktop.refresh()
    }
    property Process events: Process {
        command: ["swaymsg", "-m", "-r", "-t", "subscribe", '["window","workspace","output","binding"]']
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

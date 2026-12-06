import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

// The desks and windows as Hyprland has them. What it reads goes into the desk
// state it is given.
QtObject {
    id: hypr
    required property DeskState desk
    // Special workspaces (the scratchpad) are no desks.
    readonly property var workspaces: Hyprland.workspaces.values.filter(w => w.id > 0)
    readonly property string focusedOutput: Hyprland.focusedMonitor?.name ?? ""
    // Hyprland's dispatchers are Lua; names go in as string literals.
    function dispatch(code: string): void {
        Hyprland.dispatch(code);
    }
    function address(toplevel): string {
        const value = String(toplevel.address);
        return value.startsWith("0x") ? value : "0x" + value;
    }
    function goTo(name: string): void {
        dispatch("hl.dsp.focus({ workspace = " + JSON.stringify(name) + " })");
    }
    function focus(window): void {
        dispatch("hl.dsp.focus({ window = " + JSON.stringify("address:" + window.id) + " })");
    }
    function merge(from: string, onto: string): void {
        for (const toplevel of Hyprland.toplevels.values) {
            if (toplevel.workspace?.name === from)
                dispatch("hl.dsp.window.move({ workspace = " + JSON.stringify(onto) + ", follow = false, window = " + JSON.stringify("address:" + address(toplevel)) + " })");
        }
    }
    // Hyprland names what happened, but a window's place and size only come
    // with the list of clients, which is asked for; the answer lands a moment
    // later, and is read then. The wait is never restarted, or a burst of
    // events (desks switched in quick succession) would hold it off until the
    // burst ends.
    function refresh(): void {
        Hyprland.refreshToplevels();
        if (!soon.running)
            soon.start();
    }
    property Timer soon: Timer {
        interval: 8
        onTriggered: hypr.read()
    }
    // The window in focus, by address, or empty for none. Hyprland says so
    // with every change, an empty desk included; Quickshell's own idea of the
    // active window keeps the last one there, so it is only asked at start.
    property string active: ""
    function same(a, b): bool {
        return JSON.stringify(a) === JSON.stringify(b);
    }
    function read(): void {
        const windows = [];
        let inFocus = null;
        for (const toplevel of Hyprland.toplevels.values) {
            const ipc = toplevel.lastIpcObject || {};
            const workspace = toplevel.workspace?.name ?? ipc.workspace?.name ?? "";
            if (!workspace || workspace.startsWith("special:") || ipc.mapped === false)
                continue;
            const id = address(toplevel), lit = id === active;
            windows.push({
                id: id,
                app: String(ipc.class || ipc.initialClass || ""),
                title: String(toplevel.title || ipc.title || ""),
                workspace: workspace,
                focused: lit,
                // A floating window leaves the desk behind it to be seen.
                floating: !!ipc.floating,
                urgent: !!toplevel.urgent,
                order: ipc.focusHistoryID ?? 1e9
            });
            // The ring goes round the border too, as it did on Sway, where a
            // window's rectangle held its border.
            if (lit && ipc.at && ipc.size) {
                const border = 1;
                inFocus = {
                    id: id,
                    x: ipc.at[0] - border,
                    y: ipc.at[1] - border,
                    width: ipc.size[0] + 2 * border,
                    height: ipc.size[1] + 2 * border,
                    desk: workspace
                };
            }
        }
        // Most recently used first, as Sway listed them.
        windows.sort((a, b) => a.order - b.order);
        for (const window of windows)
            delete window.order;
        const showing = {};
        for (const monitor of Hyprland.monitors.values) {
            if (monitor.activeWorkspace)
                showing[monitor.name] = monitor.activeWorkspace.name;
        }
        // On a switch, the window in focus is told a moment before its desk
        // is; the desk of the focused window is on screen, whatever the
        // monitor was last said to show, or the ring would drop in between.
        const focused = Hyprland.focusedMonitor?.name;
        if (inFocus && focused)
            showing[focused] = inFocus.desk;
        if (!same(windows, desk.windows))
            desk.windows = windows;
        if (!same(showing, desk.showing))
            desk.showing = showing;
        if (!same(inFocus, desk.inFocus)) {
            desk.inFocus = inFocus;
            calm.restart();
        }
        desk.settle();
    }
    property Connections events: Connections {
        target: Hyprland
        // Which desk each monitor shows is known the moment the event is: it
        // is read at once, and the windows once the list is back.
        function onRawEvent(event): void {
            if (event.name === "activewindowv2")
                hypr.active = event.data ? "0x" + event.data.replace(/^0x/, "") : "";
            Qt.callLater(hypr.read);
            hypr.refresh();
        }
    }
    // Nothing is said when a window is resized or dragged, so while one has
    // focus the list is asked for again: often just after focus moved, while
    // the window may still be settling, and less often after.
    property Timer calm: Timer {
        interval: 1000
    }
    property Timer watch: Timer {
        interval: hypr.calm.running ? 16 : 100
        running: hypr.desk.inFocus !== null && !ShellState.locked
        repeat: true
        onTriggered: hypr.refresh()
    }
    Component.onCompleted: {
        if (Hyprland.activeToplevel)
            active = address(Hyprland.activeToplevel);
        refresh();
    }
}

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Macos

// The desks as Rift keeps them. Rift tells of every change as it makes it and
// answers with all of its desks and their windows at once.
QtObject {
    id: via
    signal changed
    property var desks: []
    property var displays: ({})
    readonly property var workspaces: desks.map(d => ({
                name: d.name,
                monitor: via.displays[d.display_uuid] ? {
                    name: via.displays[d.display_uuid]
                } : null,
                active: d.is_active,
                urgent: false
            }))
    property var lit: null
    property string focusedOutput: ""
    property var windows: []
    property var showing: ({})
    // Rift names a window by process and number, and commands want it named that way.
    property var known: ({})

    function run(...words): void {
        Quickshell.execDetached(["rift-cli", "execute", ...words]);
    }
    function goTo(desk: string): void {
        const at = desks.findIndex(d => d.name === desk);
        if (at !== -1)
            run("workspace", "switch", String(at));
    }
    function focus(window): void {
        const own = known[window.id];
        if (!own)
            return;
        const go = ["rift-cli", "execute", "window", "focus", "--window-id", JSON.stringify(own), "--window-server-id", String(window.id)];
        // Rift focuses a window where it is, without bringing its desk up. Asking
        // for a desk that is already up would turn back to the one before it.
        const at = desks.findIndex(d => d.name === window.workspace);
        if (at === -1 || desks[at].is_active)
            Quickshell.execDetached(go);
        else
            Quickshell.execDetached(["/bin/sh", "-c", 'rift-cli execute workspace switch "$1" && shift && exec "$@"', "focus", String(at), ...go]);
    }
    function merge(from: string, onto: string): void {
        const at = desks.findIndex(d => d.name === onto);
        if (at === -1)
            return;
        for (const window of windows) {
            if (window.workspace === from)
                run("workspace", "move-window", String(at), String(window.id));
        }
    }

    function take(list): void {
        const all = [], seen = {}, own = {};
        let focus = null, output = "";
        for (const desk of list) {
            const screen = displays[desk.display_uuid] ?? "";
            if (desk.is_active && screen)
                seen[screen] = desk.name;
            if (desk.is_focused)
                output = screen;
            for (const w of desk.windows) {
                if (!w.window_server_id)
                    continue;
                own[w.window_server_id] = w.id;
                all.push({
                    id: w.window_server_id,
                    app: w.app_name ?? "",
                    title: w.title,
                    workspace: desk.name,
                    focused: w.is_focused,
                    urgent: false
                });
                if (w.is_focused)
                    focus = {
                        id: w.window_server_id,
                        desk: desk.name
                    };
            }
        }
        desks = list;
        known = own;
        windows = all;
        showing = seen;
        lit = focus;
        focusedOutput = output;
        changed();
    }
    // What an event says by itself is shown at once; the answer that follows confirms it.
    function foretell(event): void {
        if (event.type === "workspace_changed") {
            const screen = displays[event.display_uuid] ?? "";
            if (screen && showing[screen] !== event.workspace_name) {
                const next = Object.assign({}, showing);
                next[screen] = event.workspace_name;
                showing = next;
                desks = desks.map(d => d.display_uuid === event.display_uuid ? Object.assign({}, d, {
                        is_active: d.name === event.workspace_name
                    }) : d);
                changed();
            }
        } else if (event.type === "focused_window_changed") {
            const id = Object.keys(known).find(k => known[k].pid === event.window_id.pid && known[k].idx === event.window_id.idx);
            if (id !== undefined && lit?.id !== Number(id)) {
                lit = {
                    id: Number(id),
                    desk: event.workspace_name
                };
                windows = windows.map(w => w.focused === (w.id === Number(id)) ? w : Object.assign({}, w, {
                        focused: w.id === Number(id)
                    }));
                changed();
            }
        } else if (event.type === "window_title_changed") {
            const id = Object.keys(known).find(k => known[k].pid === event.window_id.pid && known[k].idx === event.window_id.idx);
            if (id !== undefined) {
                windows = windows.map(w => w.id === Number(id) ? Object.assign({}, w, {
                        title: event.new_title
                    }) : w);
                changed();
                return false;
            }
        }
        return true;
    }

    readonly property var quiet: ["layout_changed", "selection_changed", "stacks_changed", "binding_mode_changed"]
    property string serving: ""
    property bool asking: false
    property bool askAgain: false
    function ask(): void {
        if (asking) {
            askAgain = true;
            return;
        }
        asking = true;
        askAgain = false;
        answer.running = true;
    }
    property Process answer: Process {
        command: ["/bin/sh", "-c", "pgrep -xo rift; rift-cli query displays && rift-cli query workspaces"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\n").filter(line => line.length > 0);
                if (parts.length !== 3)
                    return;
                try {
                    const names = {};
                    for (const display of JSON.parse(parts[1]))
                        names[display.uuid] = display.name ?? "";
                    via.displays = names;
                    via.take(JSON.parse(parts[2]));
                } catch (_) {
                    return;
                }
                // A Rift that came back is another process, and the one listening
                // for the last goes on waiting for it without a word.
                if (via.serving && via.serving !== parts[0])
                    via.events.running = false;
                via.serving = parts[0];
            }
        }
        onExited: {
            via.asking = false;
            if (via.askAgain)
                via.ask();
        }
    }
    property Process events: Process {
        command: ["rift-cli", "subscribe", "mach", "*"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                let event;
                try {
                    event = JSON.parse(line);
                } catch (_) {
                    return;
                }
                if (via.kept.includes(event.type))
                    via.keep.restart();
                // How a desk is laid out inside is nothing the shell shows.
                if (via.quiet.includes(event.type))
                    return;
                // What the event moved is about to move on screen too.
                if (typeof ToplevelManager.expectChange === "function")
                    ToplevelManager.expectChange();
                if (via.foretell(event))
                    via.ask();
            }
        }
        // Without Rift the client exits right away. Keep looking for it.
        onExited: again.restart()
    }
    property Timer again: Timer {
        interval: 2000
        onTriggered: {
            via.events.running = true;
            via.ask();
        }
    }
    // Rift restarts with the desks as it last wrote them down, and only writes
    // when told to. Told after each change, a Rift that falls over comes back
    // with every window where it was.
    readonly property var kept: ["windows_changed", "workspace_changed", "layout_changed", "stacks_changed"]
    property Timer keep: Timer {
        interval: 1500
        onTriggered: Quickshell.execDetached(["rift-cli", "execute", "save-layout", "--master"])
    }
    // Every change comes as an event; this is for the one that somehow did not.
    property Timer reconcile: Timer {
        interval: 3000
        running: via.events.running
        repeat: true
        onTriggered: via.ask()
    }
    Component.onCompleted: ask()
}

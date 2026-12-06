pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "Search.js" as Search
import "Logic.js" as Logic
import "platform"

Scope {
    id: ask
    property string query: ""
    readonly property bool clipboard: ShellState.about === "clipboard"
    property var used: ({})
    readonly property var clips: System.clips
    property int chosen: 0
    property string armed: ""
    readonly property var results: clipboard ? Search.rank(clips, ask.query, {}, true).slice(0, 7).map(clip => ({
                kind: "clip",
                verb: "Copy",
                name: clip.name,
                detail: "",
                clip: clip.id
            })) : Logic.ask(ask.query, {
        windows: Desktop.windows,
        recent: Desktop.recent,
        apps: DesktopEntries.applications.values,
        used: used,
        face: ShellState.face,
        schemes: Theme.schemes,
        scheme: Theme.scheme,
        colour: Theme.colour
    }, new Date(), 7)
    readonly property var first: results[chosen] ?? null
    function run(result): void {
        if (!result)
            return;
        if (result.confirm && armed !== result.command) {
            armed = result.command;
            return;
        }
        ShellState.close();
        if (result.kind === "window") {
            Desktop.focus(result.window);
        } else if (result.kind === "project") {
            System.openProject(result.project);
        } else if (result.kind === "clip") {
            System.pickClip(result.clip);
        } else if (result.kind === "app") {
            if (!System.launch(result.app))
                return;
            const next = Object.assign({}, used);
            next[result.app.id] = Date.now();
            used = next;
            usedFile.setText(JSON.stringify(used));
        } else if (result.kind === "sum") {
            System.copy(result.value);
        } else if (result.kind === "command" && result.command.startsWith("view-")) {
            ShellState.show(result.command.slice(5));
        } else if (result.kind === "scheme") {
            Theme.wear(result.scheme);
        } else if (result.kind === "command" && result.command.startsWith("colour-")) {
            Theme.paint(result.command.slice(7));
        } else if (result.kind === "command") {
            const player = Media.player;
            switch (result.command) {
            case "lock":
                ShellState.menuItem = null;
                ShellState.locked = true;
                break;
            case "quiet":
                Notices.quiet = true;
                break;
            case "loud":
                Notices.quiet = false;
                break;
            case "mute":
                if (Sound.available)
                    Sound.setMuted(!Sound.muted);
                break;
            case "pause":
                player?.togglePlaying();
                break;
            case "next":
                player?.next();
                break;
            default:
                System.power(result.command);
                break;
            }
        }
    }
    FileView {
        id: usedFile
        path: Quickshell.statePath("launcher-history.json")
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                const value = JSON.parse(text());
                if (value && typeof value === "object" && !Array.isArray(value))
                    ask.used = value;
            } catch (_) {
                ask.used = {};
            }
        }
    }
}

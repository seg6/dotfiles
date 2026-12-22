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
    property var memory: Logic.memory(null)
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
        apps: Apps.list,
        settings: Apps.settings,
        memory: memory,
        face: ShellState.face,
        schemes: Theme.schemes,
        scheme: Theme.scheme,
        wallpaper: ShellState.wallpaperEnabled,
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
        const next = Logic.remember(memory, query, result, new Date());
        if (next !== memory) {
            memory = next;
            usedFile.setText(JSON.stringify(next));
        }
        ShellState.close();
        if (result.kind === "window") {
            Desktop.focus(result.window);
        } else if (result.kind === "project") {
            System.openProject(result.project);
        } else if (result.kind === "clip") {
            System.pickClip(result.clip);
        } else if (result.kind === "app") {
            System.launch(result.app.entry);
        } else if (result.kind === "setting") {
            System.openSetting(result.setting);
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
            case "toggle-wallpaper":
                ShellState.setWallpaper("toggle");
                break;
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
                ask.memory = Logic.memory(JSON.parse(text()));
            } catch (_) {
                ask.memory = Logic.memory(null);
            }
        }
    }
}

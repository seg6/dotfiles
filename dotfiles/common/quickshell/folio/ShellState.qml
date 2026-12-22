pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "platform"

QtObject {
    id: root
    property bool asking: false
    property string about: "anything"
    property var screen: null
    property bool locked: false
    property bool keys: false
    property var menuItem: null
    property var menuScreen: null
    property real menuX: 0
    function openMenu(item, onScreen, x: real): void {
        asking = false;
        menuScreen = onScreen;
        menuX = x;
        menuItem = item;
    }
    readonly property var views: ["orbit", "dial", "numeral", "plate", "words", "wallpaper"]
    property bool wallpaperEnabled: true
    function setWallpaper(mode: string): void {
        if (mode !== "on" && mode !== "off" && mode !== "toggle")
            return;
        wallpaperEnabled = mode === "toggle" ? !wallpaperEnabled : mode === "on";
        wallpaperFile.setText(wallpaperEnabled ? "on" : "off");
    }
    property FileView wallpaperFile: FileView {
        path: Quickshell.statePath("wallpaper")
        printErrors: false
        atomicWrites: true
        onLoaded: root.wallpaperEnabled = text().trim() !== "off"
    }
    property string view: "orbit"
    function show(name: string): void {
        let at = views.indexOf(view);
        if (name === "next")
            at = (at + 1) % views.length;
        else if (name === "prev")
            at = (at + views.length - 1) % views.length;
        else if (views.includes(name))
            at = views.indexOf(name);
        else
            return;
        view = views[at];
        viewFile.setText(view);
    }
    property FileView viewFile: FileView {
        path: Quickshell.statePath("view")
        printErrors: false
        onLoaded: {
            const kept = text().trim();
            if (root.views.includes(kept))
                root.view = kept;
        }
    }
    // Which face the shell wears. A face is a whole look over the same workings:
    // to add one, name it here and load it in shell.qml.
    readonly property var faces: ["folio"]
    property string face: "folio"
    function wear(name: string): void {
        const next = name === "next" ? faces[(faces.indexOf(face) + 1) % faces.length] : name;
        if (!faces.includes(next) || next === face)
            return;
        face = next;
        faceFile.setText(face);
    }
    property FileView faceFile: FileView {
        path: Quickshell.statePath("face")
        printErrors: false
        atomicWrites: true
        onLoaded: {
            const kept = text().trim();
            if (root.faces.includes(kept))
                root.face = kept;
        }
    }
    readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Desktop.focusedOutput) || Quickshell.screens[0]
    function ask(what: string): void {
        if (asking && about === what) {
            asking = false;
            return;
        }
        about = what;
        keys = false;
        menuItem = null;
        if (asking)
            return;
        screen = focusedScreen;
        asking = true;
    }
    function close(): void {
        asking = false;
    }
    signal missedWanted(var onScreen)
    function showMissed(onScreen): void {
        missedWanted(onScreen);
    }
    property IpcHandler ipc: IpcHandler {
        target: "shell"
        function launcher(): void {
            root.ask("anything");
        }
        function clipboard(): void {
            root.ask("clipboard");
        }
        function lock(): void {
            root.asking = false;
            root.menuItem = null;
            root.locked = true;
        }
        function unlock(): void {
            root.locked = false;
        }
        function close(): void {
            root.close();
        }
        function view(name: string): void {
            root.show(name);
        }
        function face(name: string): void {
            root.wear(name);
        }
        function scheme(name: string): void {
            Theme.reread(name);
            Dress.wear(root.face);
        }
        function wallpaper(mode: string): void {
            root.setWallpaper(mode);
        }
        function colour(mode: string): void {
            Theme.paint(mode);
        }
        function keys(): void {
            root.asking = false;
            root.menuItem = null;
            root.keys = !root.keys;
        }
    }
}

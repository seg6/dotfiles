pragma Singleton
import QtQuick
import Quickshell

// What the shell asks of the system: start things, copy things, turn it off.
QtObject {
    id: system
    readonly property string home: Quickshell.env("HOME")
    // A shell started at login has a bare PATH that leaves out Homebrew.
    readonly property string path: [home + "/.local/bin", home + "/.cargo/bin", "/opt/homebrew/bin", "/usr/local/bin", Quickshell.env("PATH") || "/usr/bin:/bin"].join(":")

    function openProject(project: string): void {
        Quickshell.execDetached(["/usr/bin/env", "PATH=" + path, "/Applications/kitty.app/Contents/MacOS/kitty", "ws", "open", project]);
    }
    // False if there was nothing to start.
    function launch(app): bool {
        const command = Array.from(app.command || []);
        if (command.length === 0)
            return false;
        Quickshell.execDetached(command);
        return true;
    }
    function copy(text: string): void {
        Quickshell.clipboardText = text;
    }
    function power(what: string): void {
        const events = {
            logout: "log out",
            restart: "restart",
            shutdown: "shut down"
        };
        if (what === "sleep")
            Quickshell.execDetached(["/usr/bin/pmset", "sleepnow"]);
        else if (events[what])
            Quickshell.execDetached(["/usr/bin/osascript", "-e", 'tell application "System Events" to ' + events[what]]);
    }

    // What was copied lately, newest first. Each has an id and a name.
    // Kept in memory only, and what a password manager marks as private never arrives.
    property var copied: []
    readonly property var clips: copied.map((text, index) => ({
                id: String(index),
                name: text.replace(/\s+/g, " ").trim().slice(0, 200),
                genericName: "Clipboard history"
            }))
    function readClips(): void {
    }
    function pickClip(id: string): void {
        const text = copied[Number(id)];
        if (text !== undefined)
            Quickshell.clipboardText = text;
    }
    property Connections watch: Connections {
        target: Quickshell
        function onClipboardTextChanged() {
            const text = Quickshell.clipboardText;
            if (!text || !text.trim())
                return;
            system.copied = [text].concat(system.copied.filter(old => old !== text)).slice(0, 40);
        }
    }
}

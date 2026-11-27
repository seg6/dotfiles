pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../Search.js" as Search

// What the shell asks of the system: start things, copy things, turn it off.
QtObject {
    id: system
    readonly property string home: Quickshell.env("HOME")
    // systemd user services can have a system-only PATH. env performs
    // executable lookup with the same path inherited by the app.
    readonly property string path: [home + "/.local/bin", home + "/.cargo/bin", Quickshell.env("PATH") || "/usr/local/bin:/usr/bin"].join(":")
    // What is started gets a scope of its own: it is not part of the
    // shell, and must not be stopped when the shell is restarted.
    readonly property var scoped: ["systemd-run", "--user", "--scope", "--collect", "--quiet", "--", "/usr/bin/env", "PATH=" + path]

    function openProject(project: string): void {
        Quickshell.execDetached({
            command: scoped.concat(["kitty", "ws", "open", project])
        });
    }
    // False if there was nothing to start.
    function launch(app): bool {
        // DesktopEntry.execute() does not honor Terminal=true. Use its
        // parsed argument list, keeping quoted arguments and Path intact.
        const command = Array.from(app.command || []);
        if (command.length === 0)
            return false;
        if (app.runInTerminal)
            command.unshift("kitty", "--");
        Quickshell.execDetached({
            command: scoped.concat(command),
            workingDirectory: app.workingDirectory || home
        });
        return true;
    }
    function copy(text: string): void {
        Quickshell.execDetached(["wl-copy", "--", text]);
    }
    function power(what: string): void {
        const commands = {
            sleep: ["systemctl", "suspend"],
            logout: ["swaymsg", "exit"],
            restart: ["systemctl", "reboot"],
            shutdown: ["systemctl", "poweroff"]
        };
        if (commands[what])
            Quickshell.execDetached(commands[what]);
    }

    // What was copied lately, newest first. Each has an id and a name.
    property var clips: []
    function readClips(): void {
        clipReader.running = true;
    }
    function pickClip(id: string): void {
        // Only the numeric cliphist ID is passed as data; display text never becomes shell code.
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "folio-clipboard", id]);
    }
    property Process clipReader: Process {
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: system.clips = Search.clipboard(text)
        }
    }
}

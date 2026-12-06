pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "platform"

QtObject {
    id: root
    property var colors: ({})
    property var who: ({})
    readonly property color bg: colors.bg || "#0d0d0e"
    readonly property color fg: colors.fg || "#e6e1d5"
    readonly property color dim: colors.dim || "#8b877d"
    readonly property color faint: colors.surface_alt || "#343330"
    readonly property color signal: colors.red || "#ff4a2b"
    // A scheme with tints has marker pens: for each hue a pale wash to go over
    // a word with, and an ink for the word itself (Marker.qml).
    readonly property var tints: colors.tints ?? null
    readonly property bool tinted: tints !== null
    function wash(hue: string): color {
        return tints?.[hue]?.wash ?? "transparent";
    }
    function ink(hue: string): color {
        return tints?.[hue]?.ink ?? fg;
    }
    // In colour, the pictures go from the ground through two of the scheme's
    // hues to the ink, instead of from the ground straight to the ink.
    property bool colour: false
    function hue(name: string): color {
        return colors[name] || fg;
    }
    function paint(mode: string): void {
        colour = mode === "on" ? true : mode === "off" ? false : !colour;
        colourFile.setText(colour ? "on" : "off");
    }
    property FileView colourFile: FileView {
        path: Quickshell.statePath("colour")
        printErrors: false
        onLoaded: root.colour = text().trim() === "on"
    }
    readonly property string mono: "Departure Mono"
    readonly property string serif: "Newsreader"
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")
    readonly property int tick: 80
    readonly property real step: tick / 1000
    function unit(screen): real {
        return screen ? Math.min(1, screen.height / 1440) : 1;
    }
    function small(screen): int {
        return !screen || screen.height >= 1300 ? 22 : 11;
    }
    property FileView palette: FileView {
        path: root.configHome + "/quickshell/folio/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.colors = JSON.parse(text());
            } catch (error) {
                console.warn("Folio palette:", error);
            }
        }
    }
    // The colour schemes there are, each {name, mode}, and which is worn. The
    // worn one is learnt when `scheme` changes it and says so over IPC.
    property var schemes: []
    property string scheme: ""
    property FileView schemesFile: FileView {
        path: root.configHome + "/dotfiles/schemes/index.json"
        printErrors: false
        onLoaded: {
            try {
                root.schemes = JSON.parse(text());
            } catch (error) {
                console.warn("Folio schemes:", error);
            }
        }
    }
    // After `scheme` has moved the link: colors.json leads somewhere else now,
    // and nothing about the file itself changed to say so.
    function reread(name: string): void {
        scheme = name;
        palette.reload();
        schemesFile.reload();
    }
    function wear(name: string): void {
        wearing.command = ["sh", "-c", 'exec "$HOME/.local/bin/scheme" "$1"', "scheme", name];
        wearing.running = true;
    }
    property Process wearing: Process {
        stdout: StdioCollector {}
        stderr: StdioCollector {
            onStreamFinished: if (text.length)
                console.warn("scheme:", text)
        }
    }
    property FileView whoFile: FileView {
        path: root.configHome + "/quickshell/folio/who.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.who = JSON.parse(text());
            } catch (error) {
                console.warn("Folio who:", error);
            }
        }
    }
}

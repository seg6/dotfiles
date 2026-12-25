pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property var colors: ({})
    property var who: ({})
    property bool colour: false

    readonly property color bg: colors.bg || "#1e1b18"
    readonly property color fg: colors.fg || "#d9d0c3"
    readonly property color dim: colors.dim || "#8f8372"
    readonly property color faint: colors.surface_alt || "#3a342e"
    readonly property color signal: colors.red || "#ff5f4a"

    function hue(name: string): color {
        return colors[name] || fg;
    }

    readonly property string mono: "Departure Mono"
    readonly property string serif: "Newsreader"
    readonly property int tick: 80
    readonly property real step: tick / 1000

    function unit(screen): real {
        return screen ? Math.min(1, screen.height / 1440) : 1;
    }
    function small(screen): int {
        return !screen || screen.height >= 1300 ? 22 : 13;
    }

    readonly property string stateDir: Quickshell.env("FOLIO_GREETER_STATE") || "/var/lib/folio-greeter"
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")

    property FileView systemPalette: FileView {
        path: root.stateDir + "/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.colors = JSON.parse(text());
            } catch (error) {
                console.warn("Folio greeter palette:", error);
            }
        }
    }

    property FileView userPalette: FileView {
        path: root.configHome + "/quickshell/folio/colors.json"
        printErrors: false
        onLoaded: {
            if (Object.keys(root.colors).length === 0) {
                try {
                    root.colors = JSON.parse(text());
                } catch (error) {}
            }
        }
    }

    property FileView systemWho: FileView {
        path: root.stateDir + "/who.json"
        printErrors: false
        onLoaded: {
            try {
                root.who = JSON.parse(text());
            } catch (error) {}
        }
    }

    property FileView userWho: FileView {
        path: root.configHome + "/quickshell/folio/who.json"
        printErrors: false
        onLoaded: {
            if (Object.keys(root.who).length === 0) {
                try {
                    root.who = JSON.parse(text());
                } catch (error) {}
            }
        }
    }

    property FileView colourFile: FileView {
        path: root.stateDir + "/colour"
        printErrors: false
        onLoaded: root.colour = text().trim() === "on"
    }
}

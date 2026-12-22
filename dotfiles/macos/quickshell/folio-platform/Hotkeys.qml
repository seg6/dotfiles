import QtQuick
import Quickshell
import Quickshell.Macos
import ".."

Scope {
    GlobalShortcut {
        shortcut: "cmd+space"
        onPressed: ShellState.ask("anything")
    }
    GlobalShortcut {
        shortcut: "alt+tab"
        onPressed: ShellState.ask("anything")
    }
    GlobalShortcut {
        shortcut: "alt+shift+v"
        onPressed: ShellState.ask("clipboard")
    }
    GlobalShortcut {
        shortcut: "alt+`"
        onPressed: ShellState.show("next")
    }
    GlobalShortcut {
        shortcut: "alt+shift+`"
        onPressed: ShellState.show("prev")
    }
    GlobalShortcut {
        shortcut: "alt+t"
        onPressed: Quickshell.execDetached(["/usr/bin/env", "PATH=" + System.path, Quickshell.env("HOME") + "/.local/bin/scheme", "next"])
    }
    GlobalShortcut {
        shortcut: "alt+shift+t"
        onPressed: Theme.paint("toggle")
    }
    GlobalShortcut {
        shortcut: "alt+w"
        onPressed: ShellState.setWallpaper("toggle")
    }
    GlobalShortcut {
        shortcut: "alt+/"
        onPressed: {
            ShellState.asking = false;
            ShellState.keys = !ShellState.keys;
        }
    }
    GlobalShortcut {
        shortcut: "alt+escape"
        onPressed: {
            ShellState.asking = false;
            ShellState.locked = true;
        }
    }
}

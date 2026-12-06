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
        shortcut: "cmd+shift+v"
        onPressed: ShellState.ask("clipboard")
    }
    GlobalShortcut {
        shortcut: "cmd+`"
        onPressed: ShellState.show("next")
    }
    GlobalShortcut {
        shortcut: "cmd+shift+`"
        onPressed: ShellState.show("prev")
    }
    GlobalShortcut {
        shortcut: "ctrl+cmd+t"
        onPressed: Theme.paint("toggle")
    }
    GlobalShortcut {
        shortcut: "cmd+/"
        onPressed: {
            ShellState.asking = false;
            ShellState.keys = !ShellState.keys;
        }
    }
    GlobalShortcut {
        shortcut: "cmd+escape"
        onPressed: {
            ShellState.asking = false;
            ShellState.locked = true;
        }
    }
}

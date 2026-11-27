import QtQuick
import Quickshell
import Quickshell.Macos
import ".."

// The shell's own shortcuts. Sway binds these on Linux; here the shell asks
// macOS for them itself.
Scope {
    GlobalShortcut {
        shortcut: "cmd+space"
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

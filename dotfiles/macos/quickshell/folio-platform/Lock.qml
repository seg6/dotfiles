pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Macos
import ".."

// A cover over every screen. macOS keeps its own lock screen, so this is not a
// security boundary: keep the system asking for a password after sleep.
Scope {
    LockAuth {
        id: checker
        config: "screensaver"
    }
    MacSessionLock {
        locked: ShellState.locked
        MacSessionLockSurface {
            id: surface
            color: Theme.bg
            LockFace {
                anchors.fill: parent
                screen: surface.screen
                auth: checker
            }
        }
    }
}

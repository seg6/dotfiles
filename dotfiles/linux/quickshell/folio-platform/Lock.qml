pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

// The session lock the compositor provides: if the shell dies, it stays locked.
Scope {
    LockAuth {
        id: checker
        config: "folio-lock"
    }
    WlSessionLock {
        locked: ShellState.locked
        onLockStateChanged: {
            if (locked)
                Quickshell.execDetached(["dbus-send", "--session", "--type=signal", "/org/vaultd/Desktop", "org.vaultd.Desktop.ScreenLocked"]);
        }
        WlSessionLockSurface {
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

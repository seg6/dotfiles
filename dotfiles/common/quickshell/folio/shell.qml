import QtQuick
import Quickshell
import "platform"

ShellRoot {
    // The shell can have several faces over the same workings, one up at a time.
    // Folio is the only one so far; another gets a loader of its own beside this.
    LazyLoader {
        active: ShellState.face === "folio"
        Scope {
            Variants {
                model: Quickshell.screens
                Page {
                    required property var modelData
                    screen: modelData
                }
            }
            Variants {
                model: Quickshell.screens
                TopLine {
                    required property var modelData
                    screen: modelData
                }
            }
            Variants {
                model: Quickshell.screens
                BottomLine {
                    required property var modelData
                    screen: modelData
                }
            }
            Variants {
                model: Quickshell.screens
                Ring {
                    required property var modelData
                    screen: modelData
                }
            }
            Ask {}
            KeySheet {}
        }
    }
    // What the rest of the desktop wears follows the face.
    Connections {
        target: ShellState
        function onFaceChanged() {
            Dress.wear(ShellState.face);
        }
    }
    TrayMenu {}
    Lock {}
    Hotkeys {}
    Grants {}
}

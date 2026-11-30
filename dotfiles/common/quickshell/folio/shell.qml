import QtQuick
import Quickshell
import "platform"

ShellRoot {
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

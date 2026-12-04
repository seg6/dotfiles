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
            // One of each, not one per screen. The compositor closes them
            // when their screen goes away, so they are made again whenever
            // the set of screens changes.
            Variants {
                model: [Quickshell.screens.map(s => s.name).join(" ")]
                Scope {
                    required property var modelData
                    Ask {}
                    KeySheet {}
                }
            }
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

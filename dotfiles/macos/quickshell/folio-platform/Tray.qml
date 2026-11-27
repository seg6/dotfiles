pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Macos
import ".."

// The applications that keep an item in the menu bar. macOS hands these out only
// through the accessibility interface, so there are none until that is allowed.
// What the system itself puts there (the clock, Control Centre) is left to the
// menu bar, which is one move of the pointer away.
Rectangle {
    id: strip
    property var screen
    readonly property real u: Theme.unit(screen)
    readonly property var items: MacSystemTray.items.values.filter(item => !item.appId.startsWith("com.apple."))
    // A word about the icon under the pointer, and where to show it. Empty to hide.
    signal tipped(string text, real x)
    visible: items.length > 0
    width: icons.width + 20 * strip.u
    height: 38 * strip.u
    color: "transparent"
    border {
        width: 1
        color: Theme.faint
    }
    Row {
        id: icons
        anchors.centerIn: parent
        spacing: 6 * strip.u
        Repeater {
            model: strip.items
            Item {
                id: tray
                required property var modelData
                width: 30 * strip.u
                height: 30 * strip.u
                IconImage {
                    id: picture
                    anchors.centerIn: parent
                    implicitSize: 22 * strip.u
                    source: tray.modelData.icon
                    visible: false
                }
                MultiEffect {
                    anchors.fill: picture
                    source: picture
                    saturation: over.containsMouse ? 0 : -1
                    opacity: over.containsMouse ? 1 : 0.8
                }
                MouseArea {
                    id: over
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: strip.tipped(tray.modelData.tooltipTitle, tray.mapToItem(null, tray.width / 2, 0).x)
                    onExited: strip.tipped("", 0)
                    onClicked: {
                        strip.tipped("", 0);
                        // Opens the item's own menu, up where the menu bar is.
                        tray.modelData.activate();
                    }
                }
            }
        }
    }
}

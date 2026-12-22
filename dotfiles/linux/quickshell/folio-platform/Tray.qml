pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import ".."
import "../RailLogic.js" as RailLogic

Rectangle {
    id: strip
    property var screen
    readonly property real u: Theme.unit(screen)
    signal tipped(string text, real x)
    visible: SystemTray.items.values.length > 0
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
            model: SystemTray.items
            Item {
                id: tray
                required property var modelData
                readonly property bool open: ShellState.menuItem === modelData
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
                    // Qt caches named panel icons across palette changes.
                    // Keep their detail while lifting or darkening them against the new background.
                    brightness: picture.source.toString().startsWith("image://icon/") ? (Theme.bg.hslLightness < 0.5 ? 0.56 : -0.56) : 0
                    saturation: over.containsMouse || tray.open ? 0 : -1
                    opacity: over.containsMouse || tray.open ? 1 : 0.8
                }
                Rectangle {
                    visible: tray.open
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: -1
                    width: parent.width
                    height: 1
                    color: Theme.fg
                }
                MouseArea {
                    id: over
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: strip.tipped(RailLogic.trayTip(tray.modelData), tray.mapToItem(null, tray.width / 2, 0).x)
                    onExited: strip.tipped("", 0)
                    onClicked: event => {
                        strip.tipped("", 0);
                        if (event.button === Qt.MiddleButton) {
                            tray.modelData.secondaryActivate();
                        } else if (event.button === Qt.LeftButton && !tray.modelData.onlyMenu) {
                            tray.modelData.activate();
                        } else if (tray.modelData.hasMenu) {
                            ShellState.openMenu(tray.modelData, strip.screen, tray.mapToItem(null, tray.width, 0).x);
                        }
                    }
                    onWheel: event => tray.modelData.scroll(event.angleDelta.y, false)
                }
            }
        }
    }
}

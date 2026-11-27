pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "RailLogic.js" as RailLogic
import "Logic.js" as Logic
import "platform"

Surface {
    id: line
    layer: "line"
    readonly property real u: Theme.unit(screen)
    readonly property string here: Desktop.showing[screen.name] ?? ""
    readonly property var desks: RailLogic.workspaceNames(Desktop.workspaces, screen.name, Desktop.occupied)
    readonly property var lit: Desktop.windows.find(w => w.focused && w.workspace === line.here) ?? null
    readonly property var player: Media.player
    property string tip: ""
    property real tipX: 0
    // Where a camera housing cuts into the top of the screen, if it does. Nothing
    // is put under it: the line keeps to the corners and leaves the middle empty.
    readonly property bool notched: notchRight > notchLeft
    // The room right of the housing, or the whole line where there is none.
    readonly property real room: (notched ? width - notchRight : width) - 2 * 36 * u
    function say(word, text: string): void {
        tip = word.hovered ? text : "";
        if (word.hovered)
            tipX = word.mapToItem(null, word.width / 2, 0).x;
    }
    anchors {
        left: true
        right: true
        top: true
    }
    implicitHeight: 60 * u
    color: "transparent"
    onDesksChanged: Desktop.noteWaiting(Desktop.workspaces.filter(w => w.urgent).map(w => w.name))

    Row {
        id: who
        // Beside a camera housing the desks take the corner, and what is in focus follows them.
        x: line.notched ? deskRow.x + deskRow.width + deskRow.gap / 2 : 36 * line.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14 * line.u
        readonly property var words: line.lit ? Logic.inFocus(line.lit.app, line.lit.title) : ["", ""]
        Small {
            screen: line.screen
            // The lit desk already names the application there.
            visible: text.length > 0 && !line.notched
            text: who.words[0]
        }
        Small {
            screen: line.screen
            lit: false
            visible: text.length > 0
            width: Math.max(0, Math.min(implicitWidth, line.width * 0.14, line.notched ? line.notchLeft - who.x - deskRow.gap / 2 : Infinity))
            elide: Text.ElideRight
            text: who.words[1]
        }
    }

    Row {
        id: deskRow
        readonly property real gap: 48 * line.u
        x: line.notched ? 36 * line.u : Math.round(Math.max(who.x + who.width + gap, Math.min((line.width - width) / 2, status.x - gap - width)))
        anchors.verticalCenter: parent.verticalCenter
        spacing: 38 * line.u
        Repeater {
            id: deskItems
            model: line.desks
            Item {
                id: desk
                required property string modelData
                readonly property bool current: modelData === line.here
                readonly property var entry: Desktop.workspaces.find(w => w.name === modelData)
                width: label.width
                height: label.height
                Row {
                    id: label
                    spacing: 6 * line.u
                    Text {
                        text: desk.modelData
                        color: name.color
                        font {
                            family: Theme.mono
                            pixelSize: 11
                        }
                    }
                    Small {
                        id: name
                        screen: line.screen
                        lit: desk.current || !!desk.entry?.urgent
                        text: Logic.deskName(Desktop.windows, desk.modelData)
                    }
                    Rectangle {
                        visible: !!desk.entry?.urgent
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8 * line.u
                        height: width
                        radius: width / 2
                        color: Theme.signal
                        SequentialAnimation on opacity {
                            running: !!desk.entry?.urgent
                            loops: Animation.Infinite
                            NumberAnimation {
                                to: 0.25
                                duration: 900
                                easing.type: Easing.InOutSine
                            }
                            NumberAnimation {
                                to: 1
                                duration: 900
                                easing.type: Easing.InOutSine
                            }
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -10 * line.u
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Desktop.goTo(desk.modelData)
                }
            }
        }
    }

    Rectangle {
        readonly property Item under: {
            line.desks;
            return deskItems.count > 0 ? deskItems.itemAt(line.desks.indexOf(line.here)) : null;
        }
        visible: under !== null
        x: deskRow.x + (under ? under.x : 0)
        y: deskRow.y + deskRow.height + 3 * line.u
        width: under ? under.width : 0
        height: 1
        color: Theme.fg
        Behavior on x {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
    }

    Row {
        id: status
        anchors {
            right: parent.right
            rightMargin: 36 * line.u
            verticalCenter: parent.verticalCenter
        }
        spacing: 26 * line.u
        Row {
            visible: line.player !== null
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10 * line.u
            Small {
                id: playWord
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                lit: false
                text: line.player?.isPlaying ? "playing" : "paused"
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 10 * line.u
                height: width
                radius: width / 2
                color: line.player?.isPlaying ? Theme.fg : "transparent"
                border {
                    width: 1
                    color: Theme.fg
                }
            }
            Small {
                anchors.baseline: playWord.baseline
                screen: line.screen
                link: true
                // Gives way first when the line is short of room.
                width: Math.max(0, Math.min(implicitWidth, 300 * line.u, line.room - rest.width - status.spacing - playWord.width - 40 * line.u))
                elide: Text.ElideRight
                text: line.player?.trackTitle || line.player?.identity || ""
                onPressed: event => {
                    if (event.button === Qt.RightButton)
                        line.player.next();
                    else if (event.button === Qt.MiddleButton)
                        line.player.previous();
                    else
                        line.player.togglePlaying();
                }
            }
        }
        // Everything but the song, which is the part that can shrink.
        Row {
            id: rest
            anchors.verticalCenter: parent.verticalCenter
            spacing: status.spacing
            Tray {
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                onTipped: (text, x) => {
                    line.tip = text;
                    line.tipX = x;
                }
            }
            Small {
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                link: true
                lit: !Sound.muted
                text: Sound.available ? (Sound.muted ? "muted" : "vol " + Math.round(Sound.volume * 100)) : "vol —"
                onPressed: event => {
                    if (event.button === Qt.RightButton)
                        Sound.openMixer();
                    else if (Sound.available)
                        Sound.setMuted(!Sound.muted);
                }
                property real turned: 0
                onWheeled: event => {
                    if (!Sound.available)
                        return;
                    turned += event.angleDelta.y;
                    const notches = turned > 0 ? Math.floor(turned / 120) : Math.ceil(turned / 120);
                    if (notches === 0)
                        return;
                    turned -= notches * 120;
                    Sound.setVolume(Math.max(0, Math.min(Sound.loudest, Math.round(Sound.volume * 100 + notches * 2) / 100)));
                }
            }
            Small {
                id: netWord
                visible: Machine.network !== null
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                link: true
                lit: Machine.network?.up ?? false
                color: Machine.network && !Machine.network.up ? Theme.signal : (lit ? Theme.fg : Theme.dim)
                text: Machine.network?.word ?? ""
                onHoveredChanged: line.say(netWord, Machine.network?.detail ?? "")
                onPressed: Machine.open("network")
            }
            Small {
                id: vpnWord
                visible: Machine.vpn !== null
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                link: true
                text: "vpn"
                onHoveredChanged: line.say(vpnWord, Machine.vpn?.detail ?? "")
                onPressed: Machine.open("vpn")
            }
            Small {
                id: bluetoothWord
                visible: Machine.bluetooth !== null
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                link: true
                text: "bt " + (Machine.bluetooth?.count ?? "")
                onHoveredChanged: line.say(bluetoothWord, Machine.bluetooth?.detail ?? "")
                onPressed: Machine.open("bluetooth")
            }
            Small {
                id: batteryWord
                visible: Machine.battery !== null
                anchors.verticalCenter: parent.verticalCenter
                screen: line.screen
                link: true
                // Dim while plugged in, lit while it is the battery being spent.
                lit: Machine.battery?.spending ?? false
                color: Machine.battery?.low ? Theme.signal : (lit ? Theme.fg : Theme.dim)
                text: Machine.battery ? "bat " + Machine.battery.percent + (Machine.battery.charging ? "+" : "") : ""
                onHoveredChanged: line.say(batteryWord, Machine.battery?.detail ?? "")
                onPressed: Machine.open("battery")
            }
        }
    }

    PopupWindow {
        anchor.window: line
        anchor.rect.x: Math.round(Math.max(8, Math.min(line.width - implicitWidth - 8, line.tipX - implicitWidth / 2)))
        anchor.rect.y: line.height
        implicitWidth: Math.ceil(name.implicitWidth + 28 * line.u)
        implicitHeight: Math.ceil(name.implicitHeight + 18 * line.u)
        visible: line.tip.length > 0 && ShellState.menuItem === null
        color: Theme.bg
        Rectangle {
            anchors.fill: parent
            color: Theme.bg
            border {
                width: 1
                color: Theme.faint
            }
        }
        Small {
            id: name
            anchors.centerIn: parent
            screen: line.screen
            text: line.tip
        }
    }
}

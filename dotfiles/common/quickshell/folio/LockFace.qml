pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "Logic.js" as Logic

// What the locked screen shows. The platform decides how the screen is held.
Item {
    id: face
    required property var screen
    // A LockAuth: what was typed, how it went, and how to try it.
    required property var auth
    readonly property real u: Theme.unit(screen)
    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }
    Picture {
        anchors.fill: parent
        now: clock.date
    }
    Small {
        anchors {
            right: parent.right
            rightMargin: 36 * face.u
        }
        y: 19 * face.u
        screen: face.screen
        lit: false
        text: "locked"
    }
    Small {
        x: 36 * face.u
        anchors {
            bottom: parent.bottom
            bottomMargin: 19 * face.u
        }
        screen: face.screen
        text: Qt.formatDateTime(clock.date, "HH:mm:ss")
        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.margins: -8 * face.u
            color: Theme.bg
        }
    }
    Column {
        id: words
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * (0.15 + (1 - opacity) * 0.012)
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }
        }
        width: Math.min(1140 * face.u, parent.width * 0.7)
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "It is " + Logic.spokenTime(clock.date) + " on a " + Qt.formatDateTime(clock.date, "dddd") + ". This desk is locked."
            color: Theme.fg
            lineHeight: 1.12
            font {
                family: Theme.serif
                pixelSize: 52 * face.u
            }
        }
        Item {
            width: 1
            height: 60 * face.u
        }
        Row {
            id: marks
            anchors.horizontalCenter: parent.horizontalCenter
            transform: Translate {
                id: shake
            }
            SequentialAnimation {
                id: refuse
                NumberAnimation { target: shake; property: "x"; to: -14 * face.u; duration: 50 }
                NumberAnimation { target: shake; property: "x"; to: 14 * face.u; duration: 80 }
                NumberAnimation { target: shake; property: "x"; to: -8 * face.u; duration: 70 }
                NumberAnimation { target: shake; property: "x"; to: 0; duration: 70 }
            }
            Connections {
                target: face.auth
                function onVerdictChanged() {
                    if (face.auth.verdict.length > 0)
                        refuse.restart();
                }
            }
            height: 20 * face.u
            spacing: 12 * face.u
            Repeater {
                model: Math.min(face.auth.typed.length, 40)
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 12 * face.u
                    height: width
                    radius: width / 2
                    color: face.auth.checking ? Theme.dim : Theme.fg
                }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(2, 3 * face.u)
                height: 34 * face.u
                color: Theme.signal
                visible: !face.auth.checking
            }
        }
        Item {
            width: 1
            height: 34 * face.u
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: face.auth.checking ? "Checking." : (face.auth.verdict.length > 0 ? face.auth.verdict : "Type your password, then ↵.")
            color: face.auth.verdict.length > 0 && !face.auth.checking ? Theme.signal : Theme.dim
            font {
                family: Theme.serif
                pixelSize: 30 * face.u
                italic: true
            }
        }
    }
    TextInput {
        id: field
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.NoEcho
        enabled: !face.auth.checking
        text: face.auth.typed
        onTextEdited: {
            face.auth.typed = text;
            face.auth.verdict = "";
        }
        onAccepted: face.auth.attempt()
        Keys.onEscapePressed: face.auth.typed = ""
        Component.onCompleted: forceActiveFocus()
    }
    MouseArea {
        anchors.fill: parent
        onClicked: field.forceActiveFocus()
    }
}

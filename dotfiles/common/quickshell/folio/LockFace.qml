pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "Logic.js" as Logic

Item {
    id: face
    required property var screen
    required property var auth
    readonly property real u: Theme.unit(screen)
    readonly property bool showingMark: auth.mode === "touch" || auth.mode === "done"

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
    Rectangle {
        anchors.fill: where
        anchors.margins: -8 * face.u
        color: Theme.bg
    }
    Row {
        id: where
        x: 36 * face.u
        anchors {
            bottom: parent.bottom
            bottomMargin: 19 * face.u
        }
        spacing: 38 * face.u
        Small {
            screen: face.screen
            lit: false
            visible: text.length > 0
            text: Theme.who.latitude ? Theme.who.latitude + "   " + Theme.who.longitude : ""
        }
        Small {
            screen: face.screen
            lit: false
            visible: text.length > 0
            text: Theme.who.place || ""
        }
        Small {
            screen: face.screen
            lit: false
            text: Qt.locale("C").toString(clock.date, "ddd d MMM")
        }
        Small {
            screen: face.screen
            text: Qt.formatDateTime(clock.date, "HH:mm:ss")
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
            height: 56 * face.u
        }
        Item {
            width: parent.width
            height: 92 * face.u

            TouchMark {
                anchors.centerIn: parent
                width: 92 * face.u
                height: 92 * face.u
                visible: face.showingMark
                opacity: face.showingMark ? 1 : 0
                stateName: face.auth.markState
                method: face.auth.devices.method
                accentColor: Theme.fg
                dimColor: Theme.dim
                signalColor: Theme.signal
                bgColor: Theme.bg
                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }
                onDoneFinished: face.auth.finishDoneAnimation()
                onWrongFinished: face.auth.finishWrongAnimation()
            }

            Row {
                id: marks
                anchors.centerIn: parent
                visible: face.auth.mode === "password"
                opacity: visible ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }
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
                    function onPasswordRejected() {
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
        }
        Item {
            width: 1
            height: 28 * face.u
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: {
                if (face.auth.mode === "starting")
                    return "";
                if (face.auth.mode === "done")
                    return face.auth.cueText;
                if (face.auth.mode === "touch")
                    return face.auth.verdict.length > 0 ? face.auth.verdict : face.auth.cueText;
                if (face.auth.checking)
                    return "Checking.";
                if (face.auth.verdict.length > 0)
                    return face.auth.verdict;
                return "Type your password, then ↵.";
            }
            color: (face.auth.verdict.length > 0 && !face.auth.checking) || face.auth.markState === "wrong"
                ? Theme.signal
                : Theme.dim
            font {
                family: Theme.serif
                pixelSize: 30 * face.u
                italic: true
            }
        }
        Item {
            width: 1
            height: 14 * face.u
        }
        KeySelector {
            anchors.horizontalCenter: parent.horizontalCenter
            devices: face.auth.devices
            available: words.width
            visible: face.auth.mode === "touch" && face.auth.markState === "waiting" && devices.methods.length > 1
            ink: Theme.fg
            muted: Theme.dim
            accent: Theme.signal
            family: Theme.mono
            size: Math.max(13, Theme.small(face.screen))
        }
        Item {
            width: 1
            height: 12 * face.u
        }
        Small {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: face.auth.mode === "password" && !face.auth.checking && Qt.platform.os !== "osx"
            link: true
            lit: false
            screen: face.screen
            text: "try security key"
            onPressed: face.auth.retryKey()
        }
    }
    TextInput {
        id: field
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.NoEcho
        enabled: face.auth.mode === "password" && !face.auth.checking
        text: face.auth.typed
        onTextEdited: {
            face.auth.typed = text;
            face.auth.verdict = "";
        }
        onAccepted: face.auth.attempt()
        Keys.onEscapePressed: face.auth.typed = ""
        Keys.onTabPressed: {
            if (face.auth.mode === "password" && !face.auth.checking && Qt.platform.os !== "osx")
                face.auth.retryKey();
        }
        onEnabledChanged: if (enabled) forceActiveFocus()
        Component.onCompleted: if (enabled) forceActiveFocus()
    }
    Item {
        id: keyCatcher
        Component.onCompleted: if (!field.enabled) forceActiveFocus()
        focus: !field.enabled
        Keys.onPressed: event => {
            if (face.auth.mode === "touch" && face.auth.markState === "waiting"
                    && face.auth.devices.navigate(event.key)) {
                event.accepted = true;
                return;
            }
        }
    }
    Connections {
        target: face.auth
        function onModeChanged() {
            if (face.auth.mode === "password")
                field.forceActiveFocus();
            else
                keyCatcher.forceActiveFocus();
        }
    }
    MouseArea {
        anchors.fill: parent
        z: -2
        onClicked: if (!face.showingMark) field.forceActiveFocus()
    }
}

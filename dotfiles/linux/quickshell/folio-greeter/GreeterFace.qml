pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "GreeterLogic.js" as Logic

Item {
    id: face

    required property var screen
    required property var auth
    readonly property real u: GreeterTheme.unit(screen)
    readonly property bool showingMark: auth.mode === "touch" || auth.mode === "done"

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    GreeterPicture {
        anchors.fill: parent
        now: clock.date
    }

    // Top-right status label (matches Folio LockFace)
    GreeterSmall {
        anchors {
            right: parent.right
            rightMargin: 36 * face.u
        }
        y: 19 * face.u
        screen: face.screen
        lit: false
        text: face.auth.demoMode ? "greeter · demo" : face.auth.user
    }

    // Bottom-left location, date, and clock (matches Folio BottomLine)
    Rectangle {
        anchors.fill: where
        anchors.margins: -8 * face.u
        color: GreeterTheme.bg
    }
    Row {
        id: where
        x: 36 * face.u
        anchors {
            bottom: parent.bottom
            bottomMargin: 19 * face.u
        }
        spacing: 38 * face.u
        GreeterSmall {
            screen: face.screen
            lit: false
            visible: text.length > 0
            text: GreeterTheme.who.latitude ? GreeterTheme.who.latitude + "   " + GreeterTheme.who.longitude : ""
        }
        GreeterSmall {
            screen: face.screen
            lit: false
            visible: text.length > 0
            text: GreeterTheme.who.place || ""
        }
        GreeterSmall {
            screen: face.screen
            lit: false
            text: Qt.locale("C").toString(clock.date, "ddd d MMM")
        }
        GreeterSmall {
            screen: face.screen
            text: Qt.formatDateTime(clock.date, "HH:mm:ss")
        }
    }

    // Bottom-right quiet power controls
    Rectangle {
        anchors.fill: powerRow
        anchors.margins: -8 * face.u
        color: GreeterTheme.bg
    }
    Row {
        id: powerRow
        anchors {
            right: parent.right
            rightMargin: 36 * face.u
            bottom: parent.bottom
            bottomMargin: 19 * face.u
        }
        spacing: 24 * face.u

        GreeterSmall {
            screen: face.screen
            link: true
            lit: false
            text: "suspend"
            onPressed: if (!face.auth.demoMode) Quickshell.execDetached(["systemctl", "suspend"])
        }
        GreeterSmall {
            screen: face.screen
            link: true
            lit: false
            text: "reboot"
            onPressed: if (!face.auth.demoMode) Quickshell.execDetached(["systemctl", "reboot"])
        }
        GreeterSmall {
            screen: face.screen
            link: true
            lit: false
            text: "power off"
            onPressed: if (!face.auth.demoMode) Quickshell.execDetached(["systemctl", "poweroff"])
        }
    }

    // Center editorial column (matches Folio LockFace typography and rhythm)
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
            text: "It is " + Logic.spokenTime(clock.date) + " on a " + Qt.formatDateTime(clock.date, "dddd") + "."
            color: GreeterTheme.fg
            lineHeight: 1.12
            font {
                family: GreeterTheme.serif
                pixelSize: 52 * face.u
            }
        }

        Item {
            width: 1
            height: 56 * face.u
        }

        // Interaction slot: authentication mark or password dots
        Item {
            width: parent.width
            height: 92 * face.u

            TouchMark {
                id: touchMark
                anchors.centerIn: parent
                width: 92 * face.u
                height: 92 * face.u
                visible: face.showingMark
                opacity: face.showingMark ? 1 : 0
                stateName: face.auth.markState
                successDuration: 0.20
                method: face.auth.devices.method
                accentColor: GreeterTheme.fg
                dimColor: GreeterTheme.dim
                signalColor: GreeterTheme.signal
                bgColor: GreeterTheme.bg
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
                        color: face.auth.checking ? GreeterTheme.dim : GreeterTheme.fg
                    }
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(2, 3 * face.u)
                    height: 34 * face.u
                    color: GreeterTheme.signal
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
                ? GreeterTheme.signal
                : GreeterTheme.dim
            font {
                family: GreeterTheme.serif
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
            ink: GreeterTheme.fg
            muted: GreeterTheme.dim
            accent: GreeterTheme.signal
            family: GreeterTheme.mono
            size: GreeterTheme.small(face.screen)
        }
        Item {
            width: 1
            height: 12 * face.u
        }

        GreeterSmall {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: face.auth.mode === "password" && !face.auth.checking
            link: true
            lit: false
            screen: face.screen
            text: "try security key"
            onPressed: face.auth.retryKey()
        }

        GreeterSmall {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: face.auth.demoMode
            screen: face.screen
            lit: false
            text: "← → switch    1 wait    2 retry    3 done    4 password    esc quit"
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
            if (face.auth.verdict.length > 0)
                face.auth.verdict = "";
        }
        onAccepted: face.auth.submitPassword()
        Keys.onEscapePressed: {
            if (face.auth.demoMode)
                Qt.quit();
            else
                face.auth.typed = "";
        }
        Keys.onTabPressed: {
            if (face.auth.mode === "password" && !face.auth.checking)
                face.auth.retryKey();
        }
        onEnabledChanged: if (enabled) forceActiveFocus()
        Component.onCompleted: if (enabled) forceActiveFocus()
    }

    // Keep keyboard shortcuts alive when TextInput is disabled (touch/demo states)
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
            if (!face.auth.demoMode)
                return;
            if (event.key === Qt.Key_1)
                face.auth.demoState("waiting");
            else if (event.key === Qt.Key_2)
                face.auth.demoState("wrong");
            else if (event.key === Qt.Key_3)
                face.auth.demoState("done");
            else if (event.key === Qt.Key_4)
                face.auth.demoState("password");
            else if (event.key === Qt.Key_Escape)
                Qt.quit();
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
        onClicked: {
            if (face.auth.mode === "password")
                field.forceActiveFocus();
            else
                keyCatcher.forceActiveFocus();
        }
    }
}

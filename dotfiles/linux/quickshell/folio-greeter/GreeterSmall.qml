import QtQuick

Text {
    id: word
    property var screen
    property bool link: false
    property bool lit: true
    readonly property bool hovered: hover.containsMouse
    signal pressed(var event)

    color: lit ? GreeterTheme.fg : GreeterTheme.dim
    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }
    textFormat: Text.PlainText
    font {
        family: GreeterTheme.mono
        pixelSize: GreeterTheme.small(screen)
        capitalization: Font.AllUppercase
    }
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -2
        width: word.link && hover.containsMouse ? parent.width : 0
        height: 1
        color: word.color
        Behavior on width {
            NumberAnimation {
                duration: 150
                easing.type: Easing.OutCubic
            }
        }
    }
    MouseArea {
        id: hover
        anchors.fill: parent
        anchors.margins: -6
        enabled: word.link
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => word.pressed(event)
    }
}

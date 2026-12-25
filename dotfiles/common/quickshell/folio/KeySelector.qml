pragma ComponentBehavior: Bound
import QtQuick

Grid {
    id: selector
    required property var devices
    required property color ink
    required property color muted
    required property color accent
    required property string family
    required property int size
    required property real available
    columns: Math.max(1, Math.min(devices.methods.length, Math.floor(available / (size * 11))))
    horizontalItemAlignment: Grid.AlignHCenter
    columnSpacing: size
    Repeater {
        model: selector.devices.methods.length
        delegate: Item {
            id: choice
            required property int index
            readonly property bool chosen: selector.devices.selected === index + 1
            width: label.implicitWidth + selector.size
            height: Math.max(36, selector.size * 2.4)
            Text {
                id: label
                anchors.centerIn: parent
                text: selector.devices.label(choice.index)
                textFormat: Text.PlainText
                color: choice.chosen || pointer.containsMouse ? selector.ink : selector.muted
                font.family: selector.family
                font.pixelSize: selector.size
                Behavior on color { ColorAnimation { duration: 120 } }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.bottom
                    anchors.topMargin: 3
                    width: choice.chosen || pointer.containsMouse ? parent.width : 0
                    height: Math.max(1, selector.size / 12)
                    color: choice.chosen ? selector.accent : selector.muted
                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                }
            }
            MouseArea {
                id: pointer
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: selector.devices.choose(choice.index + 1)
            }
        }
    }
}

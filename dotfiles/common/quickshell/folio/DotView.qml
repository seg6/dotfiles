import QtQuick

Item {
    required property var screen
    property string here: ""
    property bool live: true
    readonly property real u: Theme.unit(screen)
    readonly property int cols: 640
    readonly property int rows: Math.max(1, Math.round(cols * height / Math.max(1, width)))
    readonly property real dot: width / cols
    readonly property size dots: Qt.size(cols, rows)
}

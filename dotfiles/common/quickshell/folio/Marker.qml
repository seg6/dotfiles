import QtQuick

// A marker pen's stroke behind a word: low on its letters, a little past both
// ends, a little askew, drawn on from left to right. Put it inside the Text it
// marks. Only a scheme with tints has marker pens; without one, or with no hue
// given, there is no stroke.
Item {
    id: stroke
    property string hue: ""
    readonly property bool on: Theme.tinted && hue !== ""
    readonly property Item word: parent
    // A word's stroke leans its own way, the same each time it is drawn.
    readonly property real tilt: (String(word.text ?? "").length * 37 % 17) / 10 - 1.2
    readonly property real reach: height * 0.42
    z: -1
    x: -reach
    y: word.height * 0.26
    height: word.height * 0.68
    width: on ? word.width + reach * 2 : 0
    visible: width > 0
    rotation: tilt
    transformOrigin: Item.Left
    Behavior on width {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }
    Rectangle {
        width: parent.width
        height: parent.height
        radius: height * 0.22
        antialiasing: true
        color: Theme.wash(stroke.hue)
    }
    // Where the felt went over twice the ink pooled, a little lower.
    Rectangle {
        x: parent.height * 0.5
        y: parent.height * 0.5
        width: Math.max(0, parent.width - parent.height * 1.1)
        height: parent.height * 0.42
        radius: height / 2
        antialiasing: true
        color: Qt.alpha(Theme.ink(stroke.hue), 0.07)
    }
}

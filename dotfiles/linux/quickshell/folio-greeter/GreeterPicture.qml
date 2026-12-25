pragma ComponentBehavior: Bound
import QtQuick
import "GreeterLogic.js" as Logic

ShaderEffect {
    id: picture
    property date now: new Date()
    property real time: 0
    property real clock: 0
    property real light: Logic.sky(now, GreeterTheme.who.latitude).light
    property real gale: 0
    property real reach: 0
    property real stir: 0
    property real pointerX: 0
    property real pointerY: 0
    property point pointer: Qt.point(pointerX, pointerY)
    property size size: Qt.size(640, Math.max(1, Math.round(640 * height / Math.max(1, width))))
    property color ink: GreeterTheme.fg
    property color paper: GreeterTheme.bg
    property color low: GreeterTheme.hue("blue")
    property color high: GreeterTheme.hue("cyan")
    property real colour: GreeterTheme.colour ? 1 : 0

    visible: GraphicsInfo.api !== GraphicsInfo.Software
    fragmentShader: Qt.resolvedUrl("Picture.frag.qsb")

    Behavior on light {
        NumberAnimation {
            duration: 4000
        }
    }
    Timer {
        interval: GreeterTheme.tick
        running: picture.visible && picture.opacity > 0
        repeat: true
        onTriggered: {
            picture.time += GreeterTheme.step;
            picture.clock += GreeterTheme.step;
        }
    }
}

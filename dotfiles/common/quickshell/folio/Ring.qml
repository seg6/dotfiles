pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "platform"

Surface {
    id: ring
    layer: "line"
    readonly property int cols: 640
    readonly property int rows: Math.max(1, Math.round(cols * height / Math.max(1, width)))
    readonly property real dot: width / cols
    function here(r: rect): vector4d {
        return Qt.vector4d(r.x - screen.x, r.y - screen.y, r.width, r.height);
    }
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    ShaderEffect {
        property real time: RingState.time
        property real cell: ring.dot
        property real nowGain: RingState.nowGain
        property real wasGain: RingState.wasGain
        property real corner: Desktop.windowCorner
        property size size: Qt.size(ring.width, ring.height)
        property vector4d now: ring.here(RingState.now)
        property vector4d was: ring.here(RingState.was)
        property color ink: Theme.fg
        anchors.fill: parent
        visible: RingState.lit
        fragmentShader: Qt.resolvedUrl("Ring.frag.qsb")
    }
    // The dots in flight cross over the windows, so they have a surface of their
    // own above them. It is empty the rest of the time and lets every click through.
    property var sky: Surface {
        screen: ring.screen
        layer: "above"
        anchors {
            left: true
            right: true
            top: true
            bottom: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        Canvas {
            id: flock
            width: ring.cols
            height: ring.rows
            transformOrigin: Item.TopLeft
            scale: ring.dot
            smooth: false
            Connections {
                target: RingState
                function onTravelChanged() {
                    flock.requestPaint();
                }
                function onBirdsChanged() {
                    flock.requestPaint();
                }
            }
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                if (!RingState.flying)
                    return;
                ctx.fillStyle = Theme.fg;
                const k = RingState.travel, dot = ring.dot, ox = ring.screen.x, oy = ring.screen.y;
                const settling = RingState.doing === "flock" ? 0.72 : 0.5;
                for (const bird of RingState.birds) {
                    const f = RingState.ramp(bird.delay, bird.delay + bird.span, k);
                    if (f <= 0) {
                        if (!bird.waits || bird.seed > RingState.ease(RingState.ramp(0, 0.3, k)) * 0.55)
                            continue;
                    } else if (f >= 1 && bird.seed > 1 - RingState.ease(RingState.ramp(settling, 1, k))) {
                        continue;
                    }
                    const e = RingState.ease(f);
                    const dx = bird.to[0] - bird.from[0], dy = bird.to[1] - bird.from[1];
                    const len = Math.hypot(dx, dy) || 1, arc = Math.sin(e * Math.PI) * bird.bend;
                    const x = bird.from[0] + dx * e - dy / len * arc - ox, y = bird.from[1] + dy * e + dx / len * arc - oy;
                    ctx.fillRect(Math.floor(x / dot), Math.floor(y / dot), 1, 1);
                }
            }
        }
    }
}

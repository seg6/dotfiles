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
    function touches(r: rect): bool {
        return r.width > 0 && r.x < screen.x + screen.width && r.x + r.width > screen.x && r.y < screen.y + screen.height && r.y + r.height > screen.y;
    }
    readonly property bool mine: touches(RingState.now) || touches(RingState.was)
    function whole(r: var): vector4d {
        return r ? Qt.vector4d(r.x, r.y, r.width, r.height) : Qt.vector4d(0, 0, 0, 0);
    }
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
        property color ink: Theme.colour ? Theme.hue("cyan") : Theme.fg
        anchors.fill: parent
        visible: RingState.lit && ring.mine && !RingState.afloat
        fragmentShader: Qt.resolvedUrl("Ring.frag.qsb")
    }
    // The dots in flight cross over the windows, and a floating window's ring
    // would be hidden by those under it, so both have a surface of their own
    // above the windows, covering the screen only while needed: a surface over
    // everything costs the compositor on every frame of what is under it. At
    // rest it shrinks to a pixel rather than closing, because Hyprland hands
    // focus to the window under the pointer when a surface closes, and that
    // shut 1Password's Quick Access as it opened. It lets every click through.
    property var sky: Surface {
        screen: ring.screen
        layer: "above"
        visible: ring.mine
        implicitWidth: 1
        implicitHeight: 1
        anchors {
            left: true
            right: RingState.flying || RingState.afloat
            top: true
            bottom: RingState.flying || RingState.afloat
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
            property color ink: Theme.colour ? Theme.hue("cyan") : Theme.fg
            anchors.fill: parent
            visible: RingState.lit && ring.mine && RingState.afloat && !RingState.flying
            fragmentShader: Qt.resolvedUrl("Ring.frag.qsb")
        }
        ShaderEffect {
            readonly property var flight: RingState.flight
            property real most: 620
            property real count: flight?.count ?? 0
            property real travel: RingState.travel
            property real gathering: flight?.gathering ? 1 : 0
            property real seed: flight?.seed ?? 0
            property real far: flight?.far ?? 1
            property real cell: ring.dot
            property real fromAt: flight?.fromAt ?? 0
            property real toAt: flight?.toAt ?? 0
            property point origin: Qt.point(ring.screen.x, ring.screen.y)
            property point near: flight?.near ?? Qt.point(0, 0)
            property vector4d from: ring.whole(flight?.from)
            property vector4d to: ring.whole(flight?.to)
            property color ink: Theme.colour ? Theme.hue("cyan") : Theme.fg
            anchors.fill: parent
            visible: RingState.flying
            mesh: GridMesh {
                resolution: Qt.size(620 * 3, 1)
            }
            vertexShader: Qt.resolvedUrl("Flock.vert.qsb")
            fragmentShader: Qt.resolvedUrl("Flock.frag.qsb")
        }
    }
}

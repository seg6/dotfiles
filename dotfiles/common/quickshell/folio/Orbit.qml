pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "Logic.js" as Logic
import "platform"

DotView {
    id: orbit
    readonly property real centerX: cols / 2
    readonly property real centerY: rows / 2 - 4
    readonly property real squash: 0.40
    readonly property var desks: Logic.orbits(Desktop.windows, here, Desktop.waitingSince, Desktop.lastSeen)
    property var placed: []
    property real time: 0
    property int hovered: -1
    property int dragging: -1
    property point hand: Qt.point(0, 0)
    readonly property var stars: {
        const list = [];
        let seed = 7;
        for (let i = 0; i < 90; i++) {
            seed = (seed * 16807) % 2147483647;
            const x = seed % cols;
            seed = (seed * 16807) % 2147483647;
            list.push([x, seed % rows]);
        }
        return list;
    }
    function place(): void {
        const most = Math.max(1, desks.length);
        const gap = Math.min(46, (296 - 62) / most);
        placed = desks.map((d, i) => {
            const ring = 62 + i * gap;
            const turn = Number(d.desk) * 2.399 || i * 2.399;
            const angle = turn + time * 0.055 / (1 + i * 0.45);
            const size = 9 + 4.5 * Math.min(d.count, 4);
            const held = i === dragging;
            return Object.assign({}, d, {
                x: held ? hand.x : centerX + ring * Math.cos(angle),
                y: held ? hand.y : centerY + ring * Math.sin(angle) * squash,
                r: size,
                ring: ring
            });
        });
    }
    // Back to front, and as the shader takes a desk: where it is, how big, and
    // the ring it goes round, negative when it is waiting.
    readonly property var order: placed.map((b, i) => i).sort((a, b) => placed[a].y - placed[b].y)
    function drawn(at: int): vector4d {
        const b = placed[order[at]];
        return b ? Qt.vector4d(b.x, b.y, b.r, b.urgent ? -b.ring : b.ring) : Qt.vector4d(0, 0, 0, 0);
    }
    function under(x: real, y: real, except: int): int {
        for (let i = 0; i < placed.length; i++) {
            if (i !== except && Math.hypot(placed[i].x - x, placed[i].y - y) < placed[i].r + 4)
                return i;
        }
        return -1;
    }
    onDesksChanged: place()
    Timer {
        interval: Theme.tick
        running: orbit.live && orbit.visible
        repeat: true
        onTriggered: {
            if (orbit.hovered === -1 && orbit.dragging === -1)
                orbit.time += Theme.step;
            orbit.place();
        }
    }
    // The stars never move, so they are painted once; everything that does is
    // drawn by the shader from where the desks are.
    Canvas {
        id: sheet
        readonly property real fine: orbit.screen?.devicePixelRatio ?? 1
        width: orbit.cols / fine
        height: orbit.rows / fine
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.scale(1 / fine, 1 / fine);
            ctx.fillStyle = "#000000";
            ctx.fillRect(0, 0, orbit.cols, orbit.rows);
            ctx.fillStyle = "#ffffff";
            for (const s of orbit.stars)
                ctx.fillRect(s[0], s[1], 1, 1);
        }
    }
    ShaderEffect {
        property var stars: ShaderEffectSource {
            sourceItem: sheet
            hideSource: true
            smooth: false
            textureSize: orbit.dots
        }
        property size size: orbit.dots
        property point center: Qt.point(orbit.centerX, orbit.centerY)
        property real squash: orbit.squash
        property real count: Math.min(12, orbit.order.length)
        property real pulse: Math.sin(orbit.time * 3) * 0.8
        property point marked: Qt.point(orbit.hovered === -1 ? -1 : orbit.order.indexOf(orbit.hovered), orbit.dragging === -1 ? -1 : orbit.order.indexOf(orbit.dragging))
        property vector4d p0: orbit.drawn(0)
        property vector4d p1: orbit.drawn(1)
        property vector4d p2: orbit.drawn(2)
        property vector4d p3: orbit.drawn(3)
        property vector4d p4: orbit.drawn(4)
        property vector4d p5: orbit.drawn(5)
        property vector4d p6: orbit.drawn(6)
        property vector4d p7: orbit.drawn(7)
        property vector4d p8: orbit.drawn(8)
        property vector4d p9: orbit.drawn(9)
        property vector4d p10: orbit.drawn(10)
        property vector4d p11: orbit.drawn(11)
        property color ink: Theme.fg
        property color paper: "transparent"
        property color low: Theme.hue("magenta")
        property color high: Theme.hue("cyan")
        property real colour: Theme.colour ? 1 : 0
        property color signal: Theme.signal
        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("Orbit.frag.qsb")
    }
    Repeater {
        model: orbit.placed.length
        Item {
            id: tag
            required property int index
            readonly property var modelData: orbit.placed[index] ?? ({})
            readonly property bool onRight: modelData.x >= orbit.centerX
            x: onRight ? (modelData.x + modelData.r + 6) * orbit.dot : (modelData.x - modelData.r - 6) * orbit.dot - width
            y: modelData.y * orbit.dot - height / 2
            width: words.width
            height: words.height
            Rectangle {
                anchors.fill: parent
                anchors.margins: -8 * orbit.u
                color: Theme.bg
            }
            Column {
                id: words
                Row {
                    anchors.right: tag.onRight ? undefined : parent.right
                    spacing: 6 * orbit.u
                    Small {
                        screen: orbit.screen
                        lit: false
                        font.pixelSize: Theme.small(orbit.screen) * 0.72
                        text: tag.modelData.desk
                    }
                    Small {
                        screen: orbit.screen
                        text: tag.modelData.name
                    }
                }
                Small {
                    anchors.right: tag.onRight ? undefined : parent.right
                    screen: orbit.screen
                    lit: !tag.modelData.urgent
                    color: tag.modelData.urgent ? Theme.signal : Qt.darker(Theme.fg, 1.25)
                    text: {
                        const count = tag.modelData.count + (tag.modelData.count === 1 ? " window" : " windows");
                        if (tag.modelData.urgent)
                            return count + " · waiting";
                        return count + (tag.modelData.seen ? " · " + Logic.ago(Date.now() - tag.modelData.seen) : "");
                    }
                }
            }
        }
    }
    MouseArea {
        id: mouse
        property point from: Qt.point(0, 0)
        property int held: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: orbit.hovered !== -1 || orbit.dragging !== -1 ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPositionChanged: event => {
            const x = event.x / orbit.dot, y = event.y / orbit.dot;
            orbit.hand = Qt.point(x, y);
            if (held !== -1 && orbit.dragging === -1 && Math.hypot(x - from.x, y - from.y) > 6)
                orbit.dragging = held;
            orbit.hovered = orbit.under(x, y, orbit.dragging);
            if (orbit.dragging !== -1)
                orbit.place();
        }
        onPressed: event => {
            from = Qt.point(event.x / orbit.dot, event.y / orbit.dot);
            held = orbit.under(from.x, from.y, -1);
        }
        onReleased: event => {
            const x = event.x / orbit.dot, y = event.y / orbit.dot;
            if (orbit.dragging !== -1) {
                const onto = orbit.under(x, y, orbit.dragging);
                if (onto !== -1)
                    Desktop.merge(orbit.placed[orbit.dragging].desk, orbit.placed[onto].desk);
                orbit.dragging = -1;
            } else if (held !== -1) {
                Desktop.goTo(orbit.placed[held].desk);
            } else {
                ShellState.ask("anything");
            }
            held = -1;
            orbit.place();
        }
        onExited: orbit.hovered = -1
    }
    Component.onCompleted: place()
}

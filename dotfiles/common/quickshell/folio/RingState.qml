pragma Singleton
import QtQuick
import Quickshell
import "platform"

// The ring of light around the window the keyboard goes to, as one thing for
// the whole desktop. Each screen draws the part of it that falls there, so the
// ring and the dots it turns into can cross from one screen to the next.
QtObject {
    id: ring
    readonly property var seen: Desktop.inFocus
    property int shown: 0
    property string desk: ""
    // Where the ring is and where it was, in the coordinates screens are placed in.
    property rect now: Qt.rect(0, 0, 0, 0)
    property rect was: Qt.rect(0, 0, 0, 0)
    // What it is doing: at "rest", fading "out", its dots in a "flock" from one
    // window to the next, or a "gather" of dots from around a window onto it.
    property string doing: "rest"
    property real travel: 1
    property real bloom: 1
    property real time: 0
    property var birds: []
    readonly property real nowGain: (doing === "flock" ? ease(ramp(0.72, 1, travel)) : (doing === "gather" ? ease(ramp(0.5, 1, travel)) : (doing === "out" ? 0 : 1))) * bloom
    readonly property real wasGain: doing === "flock" ? 1 - ease(ramp(0, 0.3, travel)) : (doing === "out" ? 1 - ease(travel) : 0)
    readonly property bool lit: now.width > 0 || doing !== "rest"
    readonly property bool flying: doing === "flock" || doing === "gather"
    function ramp(from: real, to: real, value: real): real {
        return Math.max(0, Math.min(1, (value - from) / (to - from)));
    }
    function ease(k: real): real {
        return k * k * (3 - 2 * k);
    }
    function clamp(v: real, lo: real, hi: real): real {
        return Math.max(lo, Math.min(hi, v));
    }
    // A point on the edge of a rect, a distance clockwise from its top left, pushed outward.
    function edge(s: real, r: rect, off: real): var {
        const round = 2 * (r.width + r.height);
        s = ((s % round) + round) % round;
        if (s < r.width)
            return [r.x + s, r.y - off];
        s -= r.width;
        if (s < r.height)
            return [r.x + r.width + off, r.y + s];
        s -= r.height;
        if (s < r.width)
            return [r.x + r.width - s, r.y + r.height + off];
        return [r.x - off, r.y + r.height - (s - r.width)];
    }
    function whereOn(x: real, y: real, r: rect): real {
        const qx = x - r.x, qy = y - r.y;
        const m = Math.min(qx, r.width - qx, qy, r.height - qy);
        const cx = clamp(qx, 0, r.width), cy = clamp(qy, 0, r.height);
        if (m === qy)
            return cx;
        if (m === r.width - qx)
            return r.width + cy;
        if (m === r.height - qy)
            return 2 * r.width + r.height - cx;
        return 2 * r.width + 2 * r.height - cy;
    }
    // The dots of the old ring, each with where it lands on the new one. Those
    // nearest the new window leave first.
    function flockTo(a: rect, b: rect): void {
        const bx = clamp(a.x + a.width / 2, b.x, b.x + b.width), by = clamp(a.y + a.height / 2, b.y, b.y + b.height);
        const ax = clamp(bx, a.x, a.x + a.width), ay = clamp(by, a.y, a.y + a.height);
        const nx = clamp(ax, b.x, b.x + b.width), ny = clamp(ay, b.y, b.y + b.height);
        const sa = whereOn(ax, ay, a), sb = whereOn(nx, ny, b);
        const ra = 2 * (a.width + a.height), rb = 2 * (b.width + b.height);
        const count = 620, list = [];
        let far = 1;
        for (let i = 0; i < count; i++) {
            const u = i / count - 0.5;
            const from = edge(sa + u * ra, a, Math.random() * 7);
            const dist = Math.hypot(from[0] - nx, from[1] - ny);
            far = Math.max(far, dist);
            list.push({
                from: from,
                to: edge(sb - u * rb, b, Math.random() * 7),
                dist: dist,
                bend: (Math.random() - 0.5) * 150,
                seed: Math.random(),
                waits: true,
                span: 0.42
            });
        }
        for (const bird of list)
            bird.delay = 0.5 * bird.dist / far + bird.seed * 0.06;
        birds = list;
    }
    // Dots from the air around a window, each with where it lands on its edge.
    function gatherOn(b: rect): void {
        const round = 2 * (b.width + b.height), count = 520, list = [];
        for (let i = 0; i < count; i++) {
            const s = i / count * round;
            list.push({
                from: edge(s + (Math.random() - 0.5) * 220, b, 30 + Math.random() * 150),
                to: edge(s, b, Math.random() * 7),
                bend: (Math.random() - 0.5) * 60,
                seed: Math.random(),
                waits: false,
                delay: Math.random() * 0.3,
                span: 0.5
            });
        }
        birds = list;
    }
    // How much of a window is on a screen. A window manager may park the windows
    // of a desk that is not showing just past a corner, where a sliver remains.
    function onScreen(w: var): real {
        let area = 0;
        for (const screen of Quickshell.screens) {
            const across = Math.min(w.x + w.width, screen.x + screen.width) - Math.max(w.x, screen.x);
            const down = Math.min(w.y + w.height, screen.y + screen.height) - Math.max(w.y, screen.y);
            if (across > 0 && down > 0)
                area += across * down;
        }
        return area / Math.max(1, w.width * w.height);
    }
    function follow(): void {
        const w = seen && onScreen(seen) > 0.3 ? seen : null, id = w ? w.id : 0;
        const target = w ? Qt.rect(w.x, w.y, w.width, w.height) : Qt.rect(0, 0, 0, 0);
        if (id === shown) {
            // The same window, moved or resized: the ring stays on it.
            if (w)
                now = target;
            return;
        }
        const from = doing === "out" ? Qt.rect(0, 0, 0, 0) : now;
        const sameDesk = w && w.desk === desk;
        shown = id;
        if (w)
            desk = w.desk;
        if (!w) {
            was = from;
            now = Qt.rect(0, 0, 0, 0);
            go("out", 300);
        } else if (from.width <= 0 || !sameDesk) {
            // Nothing to come from, or the old window went away with its desk.
            was = Qt.rect(0, 0, 0, 0);
            now = target;
            gatherOn(now);
            go("gather", 650);
        } else {
            was = from;
            now = target;
            flockTo(was, now);
            go("flock", 950);
        }
    }
    function go(what: string, lasting: int): void {
        doing = what;
        journey.stop();
        journey.duration = lasting;
        travel = 0;
        journey.start();
    }
    onSeenChanged: follow()
    property NumberAnimation journey: NumberAnimation {
        target: ring
        property: "travel"
        from: 0
        to: 1
        onFinished: {
            const landed = ring.doing !== "out";
            ring.doing = "rest";
            ring.birds = [];
            if (landed)
                ring.arrive.restart();
        }
    }
    // A little extra light as it lands.
    property NumberAnimation arrive: NumberAnimation {
        target: ring
        property: "bloom"
        from: 1.8
        to: 1
        duration: 520
        easing.type: Easing.OutCubic
    }
    // The light flows at the page's own slow tick, and smoothly while the ring is on the move.
    property Timer slowly: Timer {
        interval: Theme.tick
        running: ring.lit && !ring.smoothly.running
        repeat: true
        onTriggered: ring.time += Theme.step
    }
    property FrameAnimation smoothly: FrameAnimation {
        running: ring.journey.running || ring.arrive.running
        onTriggered: ring.time += frameTime
    }
}

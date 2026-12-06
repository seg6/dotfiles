pragma Singleton
import QtQuick
import Quickshell
import "platform"

QtObject {
    id: ring
    readonly property var seen: Desktop.inFocus
    // The window ringed, by its id: a number on Sway and the Mac, an address
    // on Hyprland, and empty for none.
    property string shown: ""
    property string desk: ""
    property rect now: Qt.rect(0, 0, 0, 0)
    property rect was: Qt.rect(0, 0, 0, 0)
    property string doing: "rest"
    property real travel: 1
    property real bloom: 1
    property real time: 0
    // What the dots in flight are drawn from: how many, from where to where, and what makes this flight unlike the last.
    property var flight: null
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
    function flockTo(a: rect, b: rect): void {
        const bx = clamp(a.x + a.width / 2, b.x, b.x + b.width), by = clamp(a.y + a.height / 2, b.y, b.y + b.height);
        const ax = clamp(bx, a.x, a.x + a.width), ay = clamp(by, a.y, a.y + a.height);
        const nx = clamp(ax, b.x, b.x + b.width), ny = clamp(ay, b.y, b.y + b.height);
        const sa = whereOn(ax, ay, a), sb = whereOn(nx, ny, b);
        const ra = 2 * (a.width + a.height), rb = 2 * (b.width + b.height);
        // The dot with furthest to go sets off last; look round the window they leave for how far that is.
        let far = 1;
        for (let i = 0; i < 64; i++) {
            const from = edge(sa + (i / 64 - 0.5) * ra, a, 3.5);
            far = Math.max(far, Math.hypot(from[0] - nx, from[1] - ny));
        }
        flight = {
            gathering: false,
            count: 620,
            from: a,
            to: b,
            fromAt: sa,
            toAt: sb,
            near: Qt.point(nx, ny),
            far: far,
            seed: Math.random()
        };
    }
    function gatherOn(b: rect): void {
        flight = {
            gathering: true,
            count: 520,
            from: b,
            to: b,
            fromAt: 0,
            toAt: 0,
            near: Qt.point(0, 0),
            far: 1,
            seed: Math.random()
        };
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
        const w = seen && onScreen(seen) > 0.3 ? seen : null, id = w ? String(w.id) : "";
        const target = w ? Qt.rect(w.x, w.y, w.width, w.height) : Qt.rect(0, 0, 0, 0);
        if (id === shown) {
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
            go("out", 180);
        } else if (from.width <= 0 || !sameDesk) {
            was = Qt.rect(0, 0, 0, 0);
            now = target;
            gatherOn(now);
            go("gather", 380);
        } else {
            was = from;
            now = target;
            flockTo(was, now);
            go("flock", 520);
        }
    }
    // A desk that is no longer showing takes its ring with it at once. Fading it
    // out where the window was would leave it hanging over whatever came up
    // instead, most of all over an empty desk.
    function vanish(): void {
        journey.stop();
        arrive.stop();
        leave.stop();
        shown = "";
        desk = "";
        was = Qt.rect(0, 0, 0, 0);
        now = Qt.rect(0, 0, 0, 0);
        flight = null;
        bloom = 1;
        doing = "rest";
    }
    property Connections desks: Connections {
        target: Desktop
        function onShowingChanged() {
            if (ring.desk && ring.lit && !Object.values(Desktop.showing).includes(ring.desk))
                ring.vanish();
        }
    }
    function go(what: string, lasting: int): void {
        doing = what;
        journey.stop();
        journey.duration = lasting;
        travel = 0;
        journey.start();
    }
    // A window coming into focus is told of before it is on screen, and the list
    // it is found in is put in order around it. Losing sight of it for a moment
    // is not it going away, which would start the ring over.
    onSeenChanged: {
        if (seen && onScreen(seen) > 0.3) {
            leave.stop();
            follow();
        } else {
            leave.restart();
        }
    }
    property Timer leave: Timer {
        interval: 60
        onTriggered: ring.follow()
    }
    property NumberAnimation journey: NumberAnimation {
        target: ring
        property: "travel"
        from: 0
        to: 1
        onFinished: {
            const landed = ring.doing !== "out";
            ring.doing = "rest";
            ring.flight = null;
            if (landed)
                ring.arrive.restart();
        }
    }
    property NumberAnimation arrive: NumberAnimation {
        target: ring
        property: "bloom"
        from: 1.8
        to: 1
        duration: 320
        easing.type: Easing.OutCubic
    }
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

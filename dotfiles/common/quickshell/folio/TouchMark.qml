pragma ComponentBehavior: Bound
import QtQuick

// Shared authentication marks and key selection for both Folio screens.
// States: "still", "waiting", "wrong", "done".
Canvas {
    id: mark

    property string method: ""
    onMethodChanged: {
        waveTime = 0;
        requestPaint();
    }
    property string stateName: "still"
    property color accentColor: "#d9d0c3"
    property color dimColor: "#8f8372"
    property color signalColor: "#ff5f4a"
    property color bgColor: "#1e1b18"

    signal wrongFinished()
    signal doneFinished()

    implicitWidth: 96
    implicitHeight: 96
    antialiasing: true
    renderStrategy: Canvas.Threaded

    property real successDuration: 0.65
    property real waveTime: 0
    property real stateElapsed: 0
    property bool emittedDone: false
    property bool emittedWrong: false

    readonly property bool animating: stateName === "waiting"
        || (stateName === "wrong" && stateElapsed < 0.95)
        || (stateName === "done" && stateElapsed < 0.80)

    onStateNameChanged: {
        stateElapsed = 0;
        emittedDone = false;
        emittedWrong = false;
        requestPaint();
    }
    onAccentColorChanged: requestPaint()
    onDimColorChanged: requestPaint()
    onSignalColorChanged: requestPaint()
    onBgColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function triggerWrong(): void {
        stateName = "wrong";
        stateElapsed = 0;
        emittedWrong = false;
        requestPaint();
    }

    function triggerDone(): void {
        stateName = "done";
        stateElapsed = 0;
        emittedDone = false;
        requestPaint();
    }

    FrameAnimation {
        running: mark.visible && mark.animating
        onTriggered: {
            const dt = Math.min(frameTime, 0.05);
            mark.waveTime += dt;
            mark.stateElapsed += dt;
            if (mark.stateName === "done" && !mark.emittedDone && mark.stateElapsed >= mark.successDuration) {
                mark.emittedDone = true;
                mark.doneFinished();
            } else if (mark.stateName === "wrong" && !mark.emittedWrong && mark.stateElapsed >= 0.65) {
                mark.emittedWrong = true;
                mark.wrongFinished();
            }
            mark.requestPaint();
        }
    }

    function ease(t) {
        return t * t * (3 - 2 * t);
    }

    function lerpColor(a, b, t) {
        const k = Math.max(0, Math.min(1, t));
        return Qt.rgba(
            a.r + (b.r - a.r) * k,
            a.g + (b.g - a.g) * k,
            a.b + (b.b - a.b) * k,
            a.a + (b.a - a.a) * k
        );
    }

    function buildSymbol(cx, cy, s) {
        if (method === "b" || method === "f" || method === "t")
            return buildFingerprint(cx, cy, s);
        if (!method)
            return [];

        const lines = [];
        function line(ridge, points) {
            lines.push({ ridge: ridge, pts: points.map(p => [cx + s * p[0], cy + s * (p[1] - 3)]) });
        }
        function arc(x, y, radius, from, to) {
            const pts = [];
            for (let i = 0; i <= 24; ++i) {
                const angle = (from + (to - from) * i / 24) * Math.PI / 180;
                pts.push([x + radius * Math.cos(angle), y + radius * Math.sin(angle)]);
            }
            return pts;
        }
        if (method === "s" || method === "n") {
            // A scanning frame, with no portrait or device silhouette.
            const corner = [[8, 19]].concat(arc(11, 11, 8, 90, 0), [[19, 8]]);
            for (const x of [-1, 1]) {
                for (const y of [-1, 1])
                    line(y < 0 ? 0 : 4, corner.map(p => [x * p[0], y * p[1]]));
            }
            const sweep = stateName === "waiting" ? Math.sin(waveTime * 2.4) * 11 : 0;
            line(2, [[-12, sweep], [12, sweep]]);
        } else {
            line(0, [[-12, 8]].concat(arc(0, -9, 12, 180, 360), [[12, 8], [-12, 8]]));
            line(2, arc(0, -8, 4, 0, 360));
            line(3, [[-8, 8], [-8, 21], [8, 21], [8, 8]]);
        }
        return lines;
    }

    function buildFingerprint(cx, cy, s) {
        const scale = 1.25 * s;
        const specs = [
            [3.5, 7.0, 4.0, null, null],
            [7.5, 12.0, 9.0, null, null],
            [11.5, 15.0, 13.0, 205.0, 228.0],
            [15.5, 14.0, 15.0, 300.0, 318.0],
            [19.5, 9.0, 13.0, 235.0, 255.0]
        ];
        const lines = [];
        for (let idx = 0; idx < specs.length; idx++) {
            const radius = scale * specs[idx][0];
            const left = scale * specs[idx][1];
            const right = scale * specs[idx][2];
            const gapFrom = specs[idx][3];
            const gapTo = specs[idx][4];
            const wide = 0.82 * radius;

            function at(deg) {
                const rad = deg * Math.PI / 180;
                return [cx + wide * Math.cos(rad), cy + radius * Math.sin(rad)];
            }
            function arc(from, to) {
                const steps = Math.max(2, Math.ceil((to - from) / 6.0));
                const pts = [];
                for (let step = 0; step <= steps; step++) {
                    pts.push(at(from + (to - from) * step / steps));
                }
                return pts;
            }

            if (gapFrom !== null) {
                const first = [[cx - wide, cy + left]].concat(arc(180.0, gapFrom));
                lines.push({ ridge: idx, pts: first });
                const second = arc(gapTo, 360.0).concat([[cx + wide, cy + right]]);
                lines.push({ ridge: idx, pts: second });
            } else {
                const full = [[cx - wide, cy + left]].concat(arc(180.0, 360.0)).concat([[cx + wide, cy + right]]);
                lines.push({ ridge: idx, pts: full });
            }
        }
        return lines;
    }

    function firstPart(pts, part) {
        if (part >= 1.0)
            return pts;
        let total = 0;
        for (let i = 1; i < pts.length; i++) {
            total += Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]);
        }
        let left = total * Math.max(0, part);
        const out = [pts[0]];
        for (let i = 1; i < pts.length; i++) {
            const dx = pts[i][0] - pts[i - 1][0];
            const dy = pts[i][1] - pts[i - 1][1];
            const step = Math.hypot(dx, dy);
            if (step >= left) {
                const f = step > 1e-6 ? left / step : 0;
                out.push([pts[i - 1][0] + dx * f, pts[i - 1][1] + dy * f]);
                break;
            }
            left -= step;
            out.push(pts[i]);
        }
        return out;
    }

    function drawRidges(ctx, lines, strokeWidth, colorFn, part) {
        ctx.lineWidth = strokeWidth;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        for (let i = 0; i < lines.length; i++) {
            const pts = firstPart(lines[i].pts, part);
            if (pts.length < 2)
                continue;
            ctx.strokeStyle = colorFn(lines[i].ridge);
            ctx.beginPath();
            ctx.moveTo(pts[0][0], pts[0][1]);
            for (let j = 1; j < pts.length; j++) {
                ctx.lineTo(pts[j][0], pts[j][1]);
            }
            ctx.stroke();
        }
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);

        const s = Math.min(width, height) / 68.0;
        let cx = width / 2.0;
        const cy = height / 2.0 + 3.0 * s;
        const strokeWidth = 2.5 * s;
        const rest = Qt.rgba(dimColor.r, dimColor.g, dimColor.b, 0.55);

        if (stateName === "still") {
            const lines = buildSymbol(cx, cy, s);
            drawRidges(ctx, lines, strokeWidth, () => dimColor, 1.0);
        } else if (stateName === "waiting") {
            const lines = buildSymbol(cx, cy, s);
            drawRidges(ctx, lines, strokeWidth, ridge => {
                const wave = Math.max(0, Math.cos(waveTime * 2.4 - ridge * 0.75));
                return lerpColor(rest, accentColor, 0.25 + 0.75 * wave * wave);
            }, 1.0);
        } else if (stateName === "wrong") {
            const since = stateElapsed;
            const shake = Math.min(1.0, since / 0.45);
            cx += Math.sin(since * 44.0) * 7.0 * s * (1.0 - shake);
            const red = 1.0 - Math.min(1.0, since / 0.9);
            const col = lerpColor(accentColor, signalColor, red);
            const lines = buildSymbol(cx, cy, s);
            drawRidges(ctx, lines, strokeWidth, () => col, 1.0);
        } else if (stateName === "done") {
            const since = stateElapsed * 0.65 / successDuration;
            const lines = buildSymbol(cx, cy, s);
            drawRidges(ctx, lines, strokeWidth, () => rest, 1.0);
            const traced = ease(Math.min(1.0, since / 0.38));
            drawRidges(ctx, lines, strokeWidth, () => accentColor, traced);

            const pop = Math.max(0.0, Math.min(1.0, (since - 0.30) / 0.25));
            if (pop > 0.0) {
                const size = 11.0 * s * (ease(pop) + 0.18 * Math.sin(pop * Math.PI));
                const bx = cx + 17.0 * s;
                const by = cy + 13.0 * s;

                ctx.fillStyle = bgColor;
                ctx.beginPath();
                ctx.arc(bx, by, size + 2.5 * s, 0, Math.PI * 2);
                ctx.fill();

                ctx.fillStyle = accentColor;
                ctx.beginPath();
                ctx.arc(bx, by, size, 0, Math.PI * 2);
                ctx.fill();

                if (pop > 0.5) {
                    const alpha = Math.min(1.0, (pop - 0.5) * 2.0);
                    ctx.strokeStyle = Qt.rgba(bgColor.r, bgColor.g, bgColor.b, alpha);
                    ctx.lineWidth = 1.9 * s;
                    ctx.lineCap = "round";
                    ctx.lineJoin = "round";
                    ctx.beginPath();
                    ctx.moveTo(bx - 4.5 * s, by + 0.2 * s);
                    ctx.lineTo(bx - 1.5 * s, by + 3.2 * s);
                    ctx.lineTo(bx + 4.5 * s, by - 3.5 * s);
                    ctx.stroke();
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "Logic.js" as Logic
import "platform"

DotView {
    id: dial
    property date now: new Date()
    readonly property real centerX: cols / 2
    readonly property real centerY: rows / 2 - 2
    property int back: 0
    readonly property date shown: new Date(now.getFullYear(), now.getMonth(), now.getDate() - back, 12)
    property var kept: []
    readonly property var spans: back === 0 ? Desktop.spans : kept
    readonly property var stats: Logic.dayStats(spans)
    readonly property var sky: Logic.sky(shown, Theme.who.latitude)
    readonly property var player: Media.player
    property real played: 0
    property var read: null
    property point hand: Qt.point(0, 0)
    readonly property var tones: [0.92, 0.50, 0.28, 0.72, 0.38, 0.84, 0.60, 0.22, 0.45]
    function tone(desk: string): real {
        const n = parseInt(desk);
        return tones[((isNaN(n) ? desk.length : n) + 8) % 9];
    }
    onSpansChanged: strip.requestPaint()
    onBackChanged: {
        kept = [];
        read = null;
    }
    FileView {
        path: dial.back > 0 ? Quickshell.statePath("day-" + Logic.dayKey(dial.shown) + ".json") : ""
        printErrors: false
        onLoaded: {
            try {
                const value = JSON.parse(text());
                dial.kept = Array.isArray(value) ? value : [];
            } catch (_) {
                dial.kept = [];
            }
        }
        onLoadFailed: dial.kept = []
    }
    Timer {
        interval: 1000
        running: dial.live && dial.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            dial.now = new Date();
            const length = dial.player?.length ?? 0;
            if (dial.player && length > 0) {
                dial.player.positionChanged();
                dial.played = Math.max(0, Math.min(1, dial.player.position / length));
            } else {
                dial.played = 0;
            }
        }
    }
    // The one thing the shader cannot work out is which desk was in use when, so
    // that is handed to it as a strip, painted again only when the day gains a span.
    Canvas {
        id: strip
        readonly property int minutes: 1440
        width: minutes
        height: 2
        antialiasing: false
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            for (const s of dial.spans) {
                const from = Logic.dayPart(s.from);
                const to = Math.max(Logic.dayPart(s.to), from + 1.5 / 1440);
                const v = Math.round(dial.tone(s.desk) * 255);
                ctx.fillStyle = "rgb(" + v + "," + v + "," + v + ")";
                ctx.fillRect(from * minutes, 0, (to - from) * minutes, height);
            }
        }
    }
    ShaderEffect {
        property var spans: ShaderEffectSource {
            sourceItem: strip
            hideSource: true
            smooth: false
            textureSize: Qt.size(strip.minutes, 1)
        }
        property size size: dial.dots
        property point center: Qt.point(dial.centerX, dial.centerY)
        property real rise: dial.sky.rise
        property real set: dial.sky.set
        property real now: dial.back === 0 ? Logic.dayPart(dial.now) : -1
        property real played: dial.player ? dial.played : -1
        property color ink: Theme.fg
        property color paper: "transparent"
        property color low: Theme.hue("blue")
        property color high: Theme.hue("yellow")
        property real colour: Theme.colour ? 1 : 0
        property color signal: Theme.signal
        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("Dial.frag.qsb")
    }
    Column {
        x: dial.centerX * dial.dot - width / 2
        y: dial.centerY * dial.dot - height / 2
        spacing: 6 * dial.u
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: dial.back === 0 ? Logic.hourMinute(dial.now) : Qt.formatDate(dial.shown, "d MMM")
            color: Theme.fg
            font {
                family: Theme.serif
                pixelSize: 96 * dial.u
            }
        }
        Small {
            anchors.horizontalCenter: parent.horizontalCenter
            screen: dial.screen
            lit: false
            text: {
                if (dial.back > 0)
                    return Qt.formatDate(dial.shown, "dddd") + " · " + (dial.back === 1 ? "yesterday" : dial.back + " days ago");
                const hour = dial.now.getHours() + dial.now.getMinutes() / 60;
                const day = Qt.formatDate(dial.now, "dddd");
                if (hour >= dial.sky.rise && hour < dial.sky.set)
                    return day + " · " + Logic.lasting((dial.sky.set - hour) * 3600000) + " of light left";
                const until = (dial.sky.rise - hour + 24) % 24;
                return day + " · light in " + Logic.lasting(until * 3600000);
            }
        }
        Small {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: dial.player !== null && (dial.player?.trackTitle ?? "") !== ""
            width: Math.min(implicitWidth, 250 * dial.u)
            elide: Text.ElideRight
            screen: dial.screen
            lit: false
            text: dial.player?.trackTitle ?? ""
        }
    }
    Column {
        x: (dial.centerX - 172) * dial.dot - width
        y: (dial.centerY - 60) * dial.dot
        spacing: 14 * dial.u
        Column {
            anchors.right: parent.right
            Small {
                anchors.right: parent.right
                screen: dial.screen
                text: dial.stats.total > 0 ? Logic.lasting(dial.stats.total) + " at work" : "nothing recorded"
            }
            Small {
                anchors.right: parent.right
                screen: dial.screen
                lit: false
                text: dial.stats.names.slice(0, 2).map(n => n.name + " " + Logic.lasting(n.ms)).join(" · ")
            }
        }
        Column {
            anchors.right: parent.right
            visible: dial.stats.longest.ms >= 60000
            Small {
                anchors.right: parent.right
                screen: dial.screen
                text: "longest stretch"
            }
            Small {
                anchors.right: parent.right
                screen: dial.screen
                lit: false
                text: Logic.lasting(dial.stats.longest.ms) + ", from " + Logic.hourMinute(dial.stats.longest.from)
            }
        }
    }
    Rectangle {
        visible: dial.read !== null
        x: dial.hand.x * dial.dot + 18 * dial.u
        y: dial.hand.y * dial.dot - height - 10 * dial.u
        width: reading.width + 20 * dial.u
        height: reading.height + 12 * dial.u
        color: Theme.bg
        border {
            width: 1
            color: Theme.dim
        }
        Small {
            id: reading
            anchors.centerIn: parent
            screen: dial.screen
            text: dial.read ? Logic.hourMinute(dial.read.from) + " – " + Logic.hourMinute(dial.read.to) + "  " + dial.read.name : ""
        }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        function where(event): var {
            const x = event.x / dial.dot - dial.centerX, y = event.y / dial.dot - dial.centerY;
            let part = Math.atan2(y, x) / (2 * Math.PI) + 0.25;
            if (part < 0)
                part += 1;
            return {
                far: Math.hypot(x, y),
                part: part
            };
        }
        onPositionChanged: event => {
            const w = where(event);
            dial.hand = Qt.point(event.x / dial.dot, event.y / dial.dot);
            dial.read = w.far >= 93 && w.far <= 115 ? (dial.spans.find(s => Logic.dayPart(s.from) <= w.part && w.part <= Math.max(Logic.dayPart(s.to), Logic.dayPart(s.from) + 1.5 / 1440)) || null) : null;
        }
        onExited: dial.read = null
        onClicked: event => {
            const w = where(event);
            if (dial.read)
                Desktop.goTo(dial.read.desk);
            else if (w.far >= 64 && w.far <= 80 && dial.player?.canSeek && dial.player.length > 0)
                dial.player.position = w.part * dial.player.length;
            else
                ShellState.ask("anything");
        }
        onWheel: event => dial.back = Math.max(0, Math.min(60, dial.back + (event.angleDelta.y > 0 ? 1 : -1)))
    }
}

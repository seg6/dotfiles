pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "Search.js" as Search
import "Logic.js" as Logic
import "platform"

Surface {
    id: ask
    layer: "overlay"
    keyboard: ShellState.asking
    screen: ShellState.screen || Quickshell.screens[0]
    readonly property real u: Theme.unit(screen)
    readonly property bool clipboard: ShellState.about === "clipboard"
    property var used: ({})
    readonly property var clips: System.clips
    property int chosen: 0
    property string armed: ""
    readonly property var results: clipboard ? Search.rank(clips, input.text, {}, true).slice(0, 7).map(clip => ({
                kind: "clip",
                verb: "Copy",
                name: clip.name,
                detail: "",
                clip: clip.id
            })) : Logic.ask(input.text, {
        windows: Desktop.windows,
        recent: Desktop.recent,
        apps: DesktopEntries.applications.values,
        used: used
    }, new Date(), 7)
    readonly property var first: results[chosen] ?? null
    function run(result): void {
        if (!result)
            return;
        if (result.confirm && armed !== result.command) {
            armed = result.command;
            return;
        }
        ShellState.close();
        if (result.kind === "window") {
            Desktop.focus(result.window);
        } else if (result.kind === "project") {
            System.openProject(result.project);
        } else if (result.kind === "clip") {
            System.pickClip(result.clip);
        } else if (result.kind === "app") {
            if (!System.launch(result.app))
                return;
            const next = Object.assign({}, used);
            next[result.app.id] = Date.now();
            used = next;
            usedFile.setText(JSON.stringify(used));
        } else if (result.kind === "sum") {
            System.copy(result.value);
        } else if (result.kind === "command" && result.command.startsWith("view-")) {
            ShellState.show(result.command.slice(5));
        } else if (result.kind === "command") {
            const player = Media.player;
            switch (result.command) {
            case "lock":
                ShellState.menuItem = null;
                ShellState.locked = true;
                break;
            case "quiet":
                Notices.quiet = true;
                break;
            case "loud":
                Notices.quiet = false;
                break;
            case "mute":
                if (Sound.available)
                    Sound.setMuted(!Sound.muted);
                break;
            case "pause":
                player?.togglePlaying();
                break;
            case "next":
                player?.next();
                break;
            default:
                // sleep, logout, restart, shutdown
                System.power(result.command);
                break;
            }
        }
    }
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    property real shown: ShellState.asking ? 1 : 0
    Behavior on shown {
        NumberAnimation {
            duration: 170
            easing.type: Easing.OutCubic
        }
    }
    color: "transparent"
    mask: ShellState.asking ? null : nothing
    Region {
        id: nothing
    }
    function begin(): void {
        input.text = "";
        chosen = 0;
        armed = "";
        input.forceActiveFocus();
        if (clipboard)
            System.readClips();
    }
    onVisibleChanged: {
        if (visible)
            begin();
    }
    Connections {
        target: ShellState
        function onAskingChanged() {
            if (ShellState.asking)
                ask.begin();
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        opacity: ask.shown
    }
    onClipboardChanged: {
        chosen = 0;
        if (clipboard)
            System.readClips();
    }
    FileView {
        id: usedFile
        path: Quickshell.statePath("launcher-history.json")
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                const value = JSON.parse(text());
                if (value && typeof value === "object" && !Array.isArray(value))
                    ask.used = value;
            } catch (_) {
                ask.used = {};
            }
        }
    }
    ShaderEffect {
        id: weather
        property real time: 0
        property real clock: 0
        property real light: 1
        property real gale: 0
        property real reach: 0
        property real stir: 0
        property point pointer: Qt.point(-1000, -1000)
        property size size: Qt.size(640, Math.max(1, Math.round(640 * height / Math.max(1, width))))
        property color ink: Theme.fg
        property color paper: Theme.bg
        anchors.fill: parent
        visible: GraphicsInfo.api !== GraphicsInfo.Software && ask.shown > 0
        opacity: 0.4 * ask.shown
        fragmentShader: Qt.resolvedUrl("Picture.frag.qsb")
        Timer {
            interval: Theme.tick
            running: weather.visible
            repeat: true
            onTriggered: weather.time += Theme.step
        }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.close()
    }
    Small {
        anchors {
            right: parent.right
            rightMargin: 36 * ask.u
        }
        y: 19 * ask.u
        opacity: ask.shown
        screen: ask.screen
        lit: false
        text: input.text.trim().length > 0 || ask.clipboard ? ask.results.length + (ask.results.length === 1 ? " answer" : " answers") : ""
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: ask.height * 0.15 + (1 - ask.shown) * 28 * ask.u
        opacity: ask.shown
        width: Math.min(1400 * ask.u, ask.width * 0.8)
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0
            Text {
                text: (ask.armed.length > 0 ? "Really " + (ask.first?.verb ?? "").toLowerCase() : (input.text.length === 0 && !ask.clipboard ? "Find" : (ask.first?.verb ?? (ask.clipboard ? "Copy" : "Find")))) + " "
                color: ask.armed.length > 0 ? Theme.signal : Theme.dim
                font: input.font
            }
            TextInput {
                id: input
                color: Theme.fg
                selectionColor: Theme.fg
                selectedTextColor: Theme.bg
                focus: true
                font {
                    family: Theme.serif
                    pixelSize: 52 * ask.u
                }
                cursorDelegate: Rectangle {
                    width: Math.max(2, 3 * ask.u)
                    color: Theme.signal
                    visible: input.activeFocus
                }
                onTextChanged: {
                    ask.chosen = 0;
                    ask.armed = "";
                }
                Rectangle {
                    anchors.top: parent.bottom
                    anchors.topMargin: -6 * ask.u
                    width: Math.max(parent.width, 12 * ask.u)
                    height: 1
                    color: Theme.fg
                }
                Keys.onPressed: event => {
                    const control = event.modifiers & Qt.ControlModifier;
                    const count = ask.results.length;
                    if (event.key === Qt.Key_Escape) {
                        ShellState.close();
                    } else if (event.key === Qt.Key_Tab) {
                        ShellState.about = ask.clipboard ? "anything" : "clipboard";
                    } else if (count > 0 && (event.key === Qt.Key_Down || (control && (event.key === Qt.Key_J || event.key === Qt.Key_N)))) {
                        ask.chosen = (ask.chosen + 1) % count;
                        ask.armed = "";
                    } else if (count > 0 && (event.key === Qt.Key_Up || (control && (event.key === Qt.Key_K || event.key === Qt.Key_P)))) {
                        ask.chosen = (ask.chosen + count - 1) % count;
                        ask.armed = "";
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        ask.run(ask.first);
                    } else if (input.text.length === 0 && !ask.clipboard && event.key >= Qt.Key_0 && event.key <= Qt.Key_9) {
                        ShellState.close();
                        Desktop.goTo(event.key === Qt.Key_0 ? "10" : String(event.key - Qt.Key_0));
                    } else {
                        return;
                    }
                    event.accepted = true;
                }
            }
            Text {
                readonly property string rest: ask.first && ask.first.kind !== "clip" && ask.first.kind !== "sum" ? Logic.rest(input.text, ask.first.name) : ""
                text: {
                    if (input.text.length === 0)
                        return ask.clipboard ? "something you copied." : "something.";
                    if (!ask.first)
                        return "";
                    if (ask.armed.length > 0)
                        return "? Press ↵ again.";
                    const tail = ask.first.detail ? ", " + ask.first.detail + "." : ".";
                    return rest.length > 0 ? rest + tail : "";
                }
                textFormat: Text.PlainText
                color: Theme.dim
                font {
                    family: Theme.serif
                    pixelSize: 52 * ask.u
                    italic: true
                }
                width: Math.min(implicitWidth, ask.width * 0.5)
                elide: Text.ElideRight
            }
        }
        Item {
            width: 1
            height: 52 * ask.u
        }
        Column {
            id: answers
            readonly property real gutter: 190 * ask.u
            readonly property var kinds: ({
                    window: "open now",
                    project: "project",
                    app: "app",
                    command: "do",
                    sum: "sum",
                    clip: "copied"
                })
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(1240 * ask.u, parent.width)
            Repeater {
                model: ask.results
                Item {
                    id: answer
                    required property var modelData
                    required property int index
                    readonly property bool chosen: ask.chosen === index
                    readonly property bool heads: index === 0 || ask.results[index - 1].kind !== modelData.kind
                    width: answers.width
                    height: 56 * ask.u
                    Rectangle {
                        anchors.fill: parent
                        color: answer.chosen ? Qt.alpha(Theme.fg, 0.07) : "transparent"
                        Behavior on color {
                            ColorAnimation {
                                duration: 110
                            }
                        }
                    }
                    Rectangle {
                        visible: answer.heads && answer.index > 0
                        width: parent.width
                        height: 1
                        color: Theme.faint
                    }
                    Small {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 18 * ask.u
                        screen: ask.screen
                        lit: false
                        visible: answer.heads
                        text: answers.kinds[answer.modelData.kind] ?? ""
                    }
                    Small {
                        anchors.verticalCenter: parent.verticalCenter
                        x: answers.gutter - 34 * ask.u
                        screen: ask.screen
                        color: Theme.signal
                        opacity: answer.chosen ? 1 : 0
                        text: "→"
                    }
                    Text {
                        id: named
                        anchors.verticalCenter: parent.verticalCenter
                        x: answers.gutter
                        text: answer.modelData.verb + " " + answer.modelData.name.replace(/\s+/g, " ")
                        textFormat: Text.PlainText
                        width: Math.min(implicitWidth, answers.width * 0.5)
                        elide: Text.ElideRight
                        color: answer.chosen ? Theme.fg : Qt.alpha(Theme.fg, 0.82)
                        font {
                            family: Theme.serif
                            pixelSize: 34 * ask.u
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: named.right
                        anchors.leftMargin: 16 * ask.u
                        anchors.right: enter.left
                        anchors.rightMargin: 16 * ask.u
                        text: answer.modelData.detail
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.dim
                        font {
                            family: Theme.serif
                            pixelSize: 34 * ask.u
                            italic: true
                        }
                    }
                    Small {
                        id: enter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: 18 * ask.u
                        screen: ask.screen
                        lit: false
                        opacity: answer.chosen ? 1 : 0
                        text: "↵"
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: ask.chosen = answer.index
                        onClicked: ask.run(answer.modelData)
                    }
                }
            }
        }
        Text {
            visible: (input.text.trim().length > 0 || ask.clipboard) && ask.results.length === 0
            anchors.horizontalCenter: parent.horizontalCenter
            text: ask.clipboard ? "Nothing copied matches that." : "Nothing answers to that."
            color: Theme.dim
            font {
                family: Theme.serif
                pixelSize: 34 * ask.u
                italic: true
            }
        }
    }
}

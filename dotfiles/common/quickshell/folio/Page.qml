pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "Logic.js" as Logic
import "platform"

Surface {
    id: page
    layer: "page"
    readonly property real u: Theme.unit(screen)
    readonly property string here: Desktop.showing[screen.name] ?? ""
    readonly property bool bare: !Desktop.windows.some(w => w.workspace === page.here && !w.floating)
    readonly property var waiting: Object.keys(Desktop.waitingSince).map(desk => ({
                name: Logic.deskName(Desktop.windows, desk).replace(/ \+\d+$/, ""),
                desk: desk,
                since: Desktop.waitingSince[desk]
            }))
    readonly property var player: Media.playing?.trackTitle ? Media.playing : null
    readonly property string headline: Logic.headline(clock.date, Theme.who.city || "")
    readonly property var facts: Logic.facts(clock.date, Desktop.windows, here, waiting, {
        playing: player ? {
            title: player.trackTitle,
            artist: player.trackArtist
        } : null,
        missed: Notices.missed
    })
    function follow(link: string): void {
        if (link.startsWith("desk:"))
            Desktop.goTo(link.slice(5));
        else if (link === "pause")
            player?.togglePlaying();
        else if (link === "missed")
            ShellState.showMissed(screen);
    }
    readonly property string view: wind.GraphicsInfo.api === GraphicsInfo.Software && ShellState.view !== "wallpaper" ? "words" : ShellState.view
    readonly property bool worded: bare && view === "words"
    readonly property bool sung: Lyrics.lines.length > 0 && Media.player !== null
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.bg
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    readonly property date pictured: Quickshell.env("FOLIO_NOW") ? new Date(Quickshell.env("FOLIO_NOW")) : clock.date
    // The views draw only their ink over the full-strength wallpaper.
    Image {
        id: backdrop
        anchors.fill: parent
        source: ShellState.wallpaperEnabled ? Qt.resolvedUrl("wallpaper.jpeg") : ""
        sourceSize.width: Math.ceil(width * (page.screen?.devicePixelRatio ?? 1))
        fillMode: Image.PreserveAspectCrop
        clip: true
        asynchronous: true
    }
    Picture {
        paper: "transparent"
        id: wind
        anchors.fill: parent
        now: page.pictured
        reach: pointer.containsMouse ? 1 : 0
        pointerX: pointer.mouseX / Math.max(1, width) * size.width
        pointerY: (pointer.mouseY - y) / Math.max(1, height) * size.height
        opacity: page.worded ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }
        }
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: page.worded
        hoverEnabled: true
        onPositionChanged: wind.disturb()
        onClicked: ShellState.ask("anything")
    }
    Column {
        visible: opacity > 0
        opacity: page.worded && !page.sung ? 1 : 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: page.height * (0.15 + (1 - opacity) * 0.012)
        Behavior on opacity {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }
        }
        width: Math.min(1140 * page.u, page.width * 0.7)
        spacing: 0
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            text: page.headline
            color: Theme.fg
            lineHeight: 1.12
            font {
                family: Theme.serif
                pixelSize: 52 * page.u
            }
        }
        Item {
            width: 1
            height: 44 * page.u
        }
        Rectangle {
            visible: page.facts.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            width: 56 * page.u
            height: 1
            color: Theme.dim
        }
        Item {
            width: 1
            height: 36 * page.u
        }
        Repeater {
            model: page.facts
            Item {
                id: fact
                required property var modelData
                readonly property real gutter: parent.width / 2 - 170 * page.u
                width: parent.width
                height: said.height + 10 * page.u
                Small {
                    anchors.right: parent.left
                    anchors.rightMargin: -fact.gutter + 14 * page.u
                    anchors.baseline: said.baseline
                    screen: page.screen
                    lit: false
                    text: fact.modelData.label
                }
                Text {
                    id: said
                    x: fact.gutter + 14 * page.u
                    width: parent.width - x
                    wrapMode: Text.Wrap
                    textFormat: Text.StyledText
                    text: fact.modelData.text
                    color: Theme.fg
                    linkColor: Theme.fg
                    font {
                        family: Theme.serif
                        pixelSize: 34 * page.u
                    }
                    onLinkActivated: link => page.follow(link)
                    HoverHandler {
                        cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor
                    }
                }
            }
        }
    }
    Item {
        id: song
        visible: opacity > 0
        opacity: page.worded && page.sung ? 1 : 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: page.height * 0.11
        width: Math.min(1500 * page.u, page.width * 0.8)
        height: page.height * 0.36
        Behavior on opacity {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }
        }
        Small {
            id: credit
            anchors.horizontalCenter: parent.horizontalCenter
            screen: page.screen
            lit: false
            text: Lyrics.title + " · " + Lyrics.artist
        }
        ListView {
            id: verses
            anchors {
                top: credit.bottom
                topMargin: 18 * page.u
                bottom: parent.bottom
                left: parent.left
                right: parent.right
            }
            clip: true
            interactive: false
            model: Lyrics.lines
            currentIndex: Math.max(0, Lyrics.at)
            preferredHighlightBegin: height * 0.32
            preferredHighlightEnd: height * 0.32
            highlightRangeMode: ListView.StrictlyEnforceRange
            highlightMoveDuration: 450
            delegate: Text {
                id: verse
                required property var modelData
                required property int index
                readonly property bool now: index === Lyrics.at
                readonly property int away: Math.abs(index - Math.max(0, Lyrics.at))
                width: verses.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: modelData.text || "·"
                color: now ? Theme.fg : Theme.dim
                opacity: now ? 1 : Math.max(0.12, 0.62 - 0.17 * (away - 1))
                bottomPadding: 12 * page.u
                font {
                    family: Theme.serif
                    pixelSize: 44 * page.u
                    italic: !now
                }
                scale: now ? 1.18 : 1
                transformOrigin: Item.Center
                Behavior on color {
                    ColorAnimation {
                        duration: 300
                    }
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: 300
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 300
                        easing.type: Easing.OutCubic
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (Media.player?.canSeek)
                            Media.player.position = verse.modelData.at;
                    }
                }
            }
        }
    }
    Item {
        id: views
        anchors.fill: parent
        opacity: page.bare && page.view !== "words" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }
        }
        Loader {
            anchors.fill: parent
            active: views.visible && page.view === "orbit"
            sourceComponent: Orbit {
                screen: page.screen
                here: page.here
                live: page.bare
            }
        }
        Loader {
            anchors.fill: parent
            active: views.visible && page.view === "dial"
            sourceComponent: Dial {
                screen: page.screen
                here: page.here
                live: page.bare
            }
        }
        Loader {
            anchors.fill: parent
            active: views.visible && page.view === "numeral"
            sourceComponent: Numeral {
                screen: page.screen
                here: page.here
                live: page.bare
            }
        }
        Loader {
            anchors.fill: parent
            active: views.visible && page.view === "plate"
            sourceComponent: Plate {
                screen: page.screen
                here: page.here
                live: page.bare
            }
        }
    }
    Rectangle {
        visible: turner.visible && backdrop.status !== Image.Ready
        opacity: turner.opacity
        anchors.centerIn: turner
        width: turner.width + 36 * page.u
        height: turner.height + 18 * page.u
        color: Theme.bg
    }
    Row {
        id: turner
        visible: opacity > 0
        opacity: page.bare && wind.GraphicsInfo.api !== GraphicsInfo.Software ? 1 : 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: page.height - 104 * page.u
        spacing: 26 * page.u
        Behavior on opacity {
            NumberAnimation {
                duration: 320
            }
        }
        Repeater {
            model: ShellState.views
            Small {
                required property string modelData
                screen: page.screen
                link: true
                lit: modelData === page.view
                mark: modelData === page.view ? "purple" : ""
                text: modelData === "wallpaper" && !ShellState.wallpaperEnabled ? "plain" : modelData
                onPressed: ShellState.show(modelData)
            }
        }
    }
}

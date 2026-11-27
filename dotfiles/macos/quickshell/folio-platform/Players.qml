pragma Singleton
import QtQuick
import Quickshell.Macos

// Whatever can play music.
QtObject {
    readonly property var values: MacMedia.players.values
}

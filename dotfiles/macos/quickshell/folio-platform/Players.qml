pragma Singleton
import QtQuick
import Quickshell.Macos

QtObject {
    readonly property var values: MacMedia.players.values
}

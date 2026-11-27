pragma Singleton
import QtQuick
import Quickshell.Services.Mpris

// Whatever can play music.
QtObject {
    readonly property var values: Mpris.players.values
}

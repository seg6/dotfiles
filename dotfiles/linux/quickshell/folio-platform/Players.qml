pragma Singleton
import QtQuick
import Quickshell.Services.Mpris

QtObject {
    readonly property var values: Mpris.players.values
}

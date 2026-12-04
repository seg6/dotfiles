pragma Singleton
import QtQuick

QtObject {
    readonly property var battery: null
    readonly property var network: null
    readonly property var vpn: null
    readonly property var bluetooth: null
    function open(what: string): void {
    }
}

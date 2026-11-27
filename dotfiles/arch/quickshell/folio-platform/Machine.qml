pragma Singleton
import QtQuick

// What a portable machine has that a desk does not: a battery, and a network that
// comes and goes. This one stays where it is, plugged into both.
QtObject {
    readonly property var battery: null
    readonly property var network: null
    readonly property var vpn: null
    readonly property var bluetooth: null
    // Whether to go easy on power.
    readonly property bool saving: false
    function open(what: string): void {
    }
}

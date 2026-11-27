pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Macos
import Quickshell.Networking
import "../Logic.js" as Logic

// What a portable machine has that a desk does not: a battery, and a network that
// comes and goes. Each is null when there is nothing to say.
QtObject {
    id: machine
    readonly property var cell: MacPower.displayDevice
    readonly property var battery: cell.isPresent ? ({
            percent: Math.round(cell.percentage * 100),
            charging: cell.state === MacPowerDeviceState.Charging,
            spending: MacPower.onBattery,
            low: MacPower.onBattery && cell.percentage <= 0.15,
            detail: MacPower.onBattery ? (cell.timeToEmpty > 0 ? Logic.lasting(cell.timeToEmpty * 1000) + " left" : "on battery") : (cell.state === MacPowerDeviceState.Charging ? (cell.timeToFull > 0 ? "full in " + Logic.lasting(cell.timeToFull * 1000) : "charging") : (cell.state === MacPowerDeviceState.FullyCharged ? "charged" : "plugged in, not charging"))
        }) : null

    // Whether to go easy on power: while the battery is what is being spent.
    readonly property bool saving: cell.isPresent && MacPower.onBattery
    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var joined: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property var network: wired ? ({
            up: true,
            word: "wired",
            detail: "ethernet on " + wired.name
        }) : (joined ? ({
            up: true,
            word: "wi-fi",
            // macOS only tells the network's name to applications allowed to know where the machine is.
            detail: (joined.name === "Wi-Fi" ? "wi-fi" : joined.name) + " · signal " + Math.round(joined.signalStrength * 100)
        }) : ({
            up: false,
            word: Networking.wifiEnabled ? "offline" : "wi-fi off",
            detail: Networking.wifiEnabled ? "not connected" : "wi-fi is turned off"
        }))

    readonly property var tunnels: devices.filter(d => d.type === DeviceType.Vpn && d.connected)
    readonly property var vpn: tunnels.length > 0 ? ({
            detail: tunnels.length === 1 ? "tunnel up on " + tunnels[0].name : tunnels.length + " tunnels up"
        }) : null

    // Only while something is connected: paired devices that are away say nothing.
    readonly property var paired: MacBluetooth.devices.values.filter(d => d.connected)
    readonly property var bluetooth: MacBluetooth.enabled && paired.length > 0 ? ({
            count: paired.length,
            detail: Logic.list(paired.map(d => d.name))
        }) : null

    function open(what: string): void {
        const panes = {
            battery: "x-apple.systempreferences:com.apple.Battery-Settings.extension",
            network: "x-apple.systempreferences:com.apple.wifi-settings-extension",
            vpn: "x-apple.systempreferences:com.apple.NetworkExtensionSettingsUI.NESettingsUIExtension",
            bluetooth: "x-apple.systempreferences:com.apple.BluetoothSettings"
        };
        if (panes[what])
            Quickshell.execDetached(["/usr/bin/open", panes[what]]);
    }
}

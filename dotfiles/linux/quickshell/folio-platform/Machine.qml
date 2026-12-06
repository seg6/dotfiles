pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import "../Logic.js" as Logic

QtObject {
    id: machine
    readonly property var cell: UPower.displayDevice
    readonly property var battery: cell.isPresent && cell.isLaptopBattery ? ({
            percent: Math.round(cell.percentage * 100),
            charging: cell.state === UPowerDeviceState.Charging,
            spending: UPower.onBattery,
            low: UPower.onBattery && cell.percentage <= 0.15,
            detail: UPower.onBattery ? (cell.timeToEmpty > 0 ? Logic.lasting(cell.timeToEmpty * 1000) + " left" : "on battery") : (cell.state === UPowerDeviceState.Charging ? (cell.timeToFull > 0 ? "full in " + Logic.lasting(cell.timeToFull * 1000) : "charging") : (cell.state === UPowerDeviceState.FullyCharged ? "charged" : "plugged in, not charging"))
        }) : null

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
            detail: joined.name + " · signal " + Math.round(joined.signalStrength * 100)
        }) : ({
            up: false,
            word: Networking.wifiEnabled ? "offline" : "wi-fi off",
            detail: Networking.wifiEnabled ? "not connected" : "wi-fi is turned off"
        }))

    // NetworkManager's devices leave out tunnels it does not manage (Tailscale,
    // WireGuard), so the kernel's list is read: tun devices, and WireGuard's type.
    property var tunnels: []
    property Process tunnelList: Process {
        command: ["sh", "-c", "for d in /sys/class/net/*; do if [ -e \"$d/tun_flags\" ] || [ \"$(cat \"$d/type\")\" = 65534 ]; then echo \"${d##*/}\"; fi; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = text.split("\n").filter(n => n);
                if (JSON.stringify(names) !== JSON.stringify(machine.tunnels))
                    machine.tunnels = names;
            }
        }
    }
    property Timer tunnelWatch: Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: machine.tunnelList.running = true
    }
    readonly property var vpn: tunnels.length > 0 ? ({
            detail: tunnels.length === 1 ? "tunnel up on " + tunnels[0] : tunnels.length + " tunnels up"
        }) : null

    readonly property var paired: Bluetooth.devices.values.filter(d => d.connected)
    readonly property var bluetooth: (Bluetooth.defaultAdapter?.enabled ?? false) && paired.length > 0 ? ({
            count: paired.length,
            detail: Logic.list(paired.map(d => d.name))
        }) : null

    function open(what: string): void {
        const tools = {
            network: "nm-connection-editor",
            vpn: "nm-connection-editor",
            bluetooth: "blueman-manager"
        };
        if (tools[what])
            Quickshell.execDetached(["uwsm", "app", "--", tools[what]]);
    }
}

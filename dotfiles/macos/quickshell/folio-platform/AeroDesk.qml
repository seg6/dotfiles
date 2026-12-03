import QtQuick
import Quickshell
import Quickshell.AeroSpace

// The desks as AeroSpace keeps them.
QtObject {
    id: via
    signal changed
    readonly property var workspaces: AeroSpace.workspaces.values.map(w => ({
                name: w.name,
                monitor: w.monitor ? {
                    name: w.monitor.name
                } : null,
                active: w.active,
                urgent: false
            }))
    readonly property var lit: AeroSpace.focusedWindow ? ({
            id: AeroSpace.focusedWindow.id,
            desk: AeroSpace.focusedWindow.workspace?.name ?? ""
        }) : null
    readonly property string focusedOutput: AeroSpace.focusedMonitor?.name ?? ""
    property var windows: []
    property var showing: ({})
    function goTo(desk: string): void {
        AeroSpace.dispatchArgs(["workspace", desk]);
    }
    function focus(window): void {
        AeroSpace.dispatchArgs(["focus", "--window-id", String(window.id)]);
    }
    function merge(from: string, onto: string): void {
        for (const window of AeroSpace.windows.values) {
            if (window.workspace?.name === from)
                window.moveToWorkspace(onto);
        }
    }
    function read(): void {
        windows = AeroSpace.windows.values.filter(w => w.workspace !== null).map(w => ({
                    id: w.id,
                    app: w.appName,
                    title: w.title,
                    workspace: w.workspace.name,
                    focused: w.focused,
                    urgent: false
                }));
        const seen = {};
        for (const monitor of AeroSpace.monitors.values) {
            if (monitor.activeWorkspace)
                seen[monitor.name] = monitor.activeWorkspace.name;
        }
        showing = seen;
        changed();
    }
    // Windows, workspaces and monitors change together, each telling of it; read once for all of them.
    property Timer gather: Timer {
        interval: 0
        onTriggered: via.read()
    }
    property Instantiator windowsWatch: Instantiator {
        model: AeroSpace.windows
        delegate: Connections {
            required property var modelData
            target: modelData
            function onChanged() {
                via.gather.restart();
            }
        }
        onObjectAdded: via.gather.restart()
        onObjectRemoved: via.gather.restart()
    }
    property Instantiator workspacesWatch: Instantiator {
        model: AeroSpace.workspaces
        delegate: Connections {
            required property var modelData
            target: modelData
            function onChanged() {
                via.gather.restart();
            }
        }
        onObjectAdded: via.gather.restart()
        onObjectRemoved: via.gather.restart()
    }
    property Instantiator monitorsWatch: Instantiator {
        model: AeroSpace.monitors
        delegate: Connections {
            required property var modelData
            target: modelData
            function onChanged() {
                via.gather.restart();
            }
        }
        onObjectAdded: via.gather.restart()
        onObjectRemoved: via.gather.restart()
    }
    Component.onCompleted: {
        AeroSpace.refresh();
        gather.restart();
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.AeroSpace
import Quickshell.Macos
import ".."

// The desktop as AeroSpace reports it.
DeskState {
    id: desktop
    // Each has a name, the monitor it is on, and whether it is active or urgent.
    // AeroSpace has no notion of an urgent workspace.
    readonly property var workspaces: AeroSpace.workspaces.values.map(w => ({
                name: w.name,
                monitor: w.monitor ? {
                    name: w.monitor.name
                } : null,
                active: w.active,
                urgent: false
            }))
    // AeroSpace says which window has the keyboard, the window server where it is.
    inFocus: {
        const id = AeroSpace.focusedWindow?.id ?? 0;
        const seen = id ? ToplevelManager.toplevels.values.find(t => t.id === id) : null;
        return seen ? {
            id: seen.id,
            x: seen.geometry.x,
            y: seen.geometry.y,
            width: seen.geometry.width,
            height: seen.geometry.height,
            desk: AeroSpace.focusedWindow?.workspace?.name ?? ""
        } : null;
    }
    windowCorner: 10
    readonly property string focusedOutput: AeroSpace.focusedMonitor?.name ?? ""
    function goTo(desk: string): void {
        AeroSpace.dispatchArgs(["workspace", desk]);
    }
    function focus(window): void {
        AeroSpace.dispatchArgs(["focus", "--window-id", String(window.id)]);
    }
    // Moves every window of one desk onto another.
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
        settle();
    }
    // Windows, workspaces and monitors change one after another; read once they have settled.
    property Timer gather: Timer {
        interval: 40
        onTriggered: desktop.read()
    }
    property Instantiator windowsWatch: Instantiator {
        model: AeroSpace.windows
        delegate: Connections {
            required property var modelData
            target: modelData
            function onChanged() {
                desktop.gather.restart();
            }
        }
        onObjectAdded: desktop.gather.restart()
        onObjectRemoved: desktop.gather.restart()
    }
    property Instantiator workspacesWatch: Instantiator {
        model: AeroSpace.workspaces
        delegate: Connections {
            required property var modelData
            target: modelData
            function onChanged() {
                desktop.gather.restart();
            }
        }
        onObjectAdded: desktop.gather.restart()
        onObjectRemoved: desktop.gather.restart()
    }
    property Instantiator monitorsWatch: Instantiator {
        model: AeroSpace.monitors
        delegate: Connections {
            required property var modelData
            target: modelData
            function onChanged() {
                desktop.gather.restart();
            }
        }
        onObjectAdded: desktop.gather.restart()
        onObjectRemoved: desktop.gather.restart()
    }
    Component.onCompleted: {
        AeroSpace.refresh();
        gather.restart();
    }
}

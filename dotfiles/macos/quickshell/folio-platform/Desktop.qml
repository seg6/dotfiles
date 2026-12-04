pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Macos
import ".."

DeskState {
    id: desktop
    // Rift keeps the desks.
    property RiftDesk via: RiftDesk {}
    Component.onCompleted: read()
    readonly property var workspaces: via?.workspaces ?? []
    inFocus: {
        const lit = via?.lit ?? null;
        const seen = lit ? ToplevelManager.toplevels.values.find(t => t.id === lit.id) : null;
        return seen ? {
            id: seen.id,
            x: seen.geometry.x,
            y: seen.geometry.y,
            width: seen.geometry.width,
            height: seen.geometry.height,
            desk: lit.desk
        } : null;
    }
    windowCorner: 10
    readonly property string focusedOutput: via?.focusedOutput ?? ""
    function goTo(desk: string): void {
        via?.goTo(desk);
    }
    function focus(window): void {
        via?.focus(window);
    }
    function merge(from: string, onto: string): void {
        via?.merge(from, onto);
    }
    function read(): void {
        windows = via?.windows ?? [];
        showing = via?.showing ?? {};
        settle();
    }
    property Connections watch: Connections {
        target: desktop.via
        function onChanged() {
            desktop.read();
        }
    }
}

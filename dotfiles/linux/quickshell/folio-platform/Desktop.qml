pragma Singleton
import QtQuick
import Quickshell
import ".."

// The desks and windows, as Hyprland has them (HyprDesk).
DeskState {
    id: desktop
    windowCorner: 10
    property HyprDesk via: HyprDesk {
        desk: desktop
    }
    readonly property var workspaces: via.workspaces
    readonly property string focusedOutput: via.focusedOutput
    function goTo(desk: string): void {
        via.goTo(desk);
    }
    function focus(window): void {
        via.focus(window);
    }
    function merge(from: string, onto: string): void {
        via.merge(from, onto);
    }
    function refresh(): void {
        via.refresh();
    }
}

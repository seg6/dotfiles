pragma Singleton
import QtQuick
import Quickshell
import ".."

// The desks and windows, from whichever compositor the session runs:
// Hyprland, or Sway while it is still there to fall back on.
DeskState {
    id: desktop
    windowCorner: 10
    readonly property bool hyprland: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
    property QtObject via: (hyprland ? hyprDesk : swayDesk).createObject(desktop, {
        desk: desktop
    })
    property Component hyprDesk: Component {
        HyprDesk {}
    }
    property Component swayDesk: Component {
        SwayDesk {}
    }
    readonly property var workspaces: via?.workspaces ?? []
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
    function refresh(): void {
        via?.refresh();
    }
}

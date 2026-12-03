import QtQuick
import Quickshell
import Quickshell.Wayland

// A window of the shell. Where it sits is one of "page" (behind everything),
// "line" (below windows), "above" (over windows) or "overlay" (above everything).
PanelWindow {
    property string layer: "line"
    property bool keyboard: false
    readonly property real notchLeft: 0
    readonly property real notchRight: 0
    readonly property bool desksLead: false
    WlrLayershell.namespace: layer === "page" ? "folio-page" : "folio"
    WlrLayershell.layer: layer === "page" ? WlrLayer.Background : (layer === "overlay" ? WlrLayer.Overlay : (layer === "above" ? WlrLayer.Top : WlrLayer.Bottom))
    WlrLayershell.keyboardFocus: keyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
}

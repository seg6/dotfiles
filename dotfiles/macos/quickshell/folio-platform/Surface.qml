import QtQuick
import Quickshell
import Quickshell.Macos

// A window of the shell. Where it sits is one of "page" (behind everything),
// "line" (below windows), "above" (over windows) or "overlay" (above everything).
PanelWindow {
    id: surface
    property string layer: "line"
    // Whether it takes the keyboard while it is up.
    property bool keyboard: false
    // The camera housing at the top of the built-in display, as the stretch of the
    // top edge it takes up. Both are 0 on a screen without one.
    readonly property real notchLeft: housing.hasNotch ? housing.notchLeftArea.x + housing.notchLeftArea.width : 0
    readonly property real notchRight: housing.hasNotch ? housing.notchRightArea.x : 0
    MacScreen {
        id: housing
        screen: surface.screen
    }
    MacPanel.level: layer === "page" ? MacPanelLevel.Desktop : (layer === "overlay" ? MacPanelLevel.Overlay : (layer === "above" ? MacPanelLevel.AboveWindows : MacPanelLevel.BelowWindows))
    MacPanel.keyboardFocus: keyboard ? MacKeyboardFocus.Exclusive : MacKeyboardFocus.None
    // An overlay is only on screen while it has something to show. macOS hands
    // the keyboard back when a window that had it goes away, and a window that
    // stays up invisibly would have to be made to let go.
    visible: layer !== "overlay" || keyboard || lingering.running
    onKeyboardChanged: {
        if (!keyboard)
            lingering.restart();
    }
    Timer {
        id: lingering
        // Long enough for the overlay to fade out.
        interval: 400
    }
}

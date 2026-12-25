pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

Scope {
    id: host
    property var auth

    FloatingWindow {
        id: preview
        title: "Folio Greeter"
        implicitWidth: 1280
        implicitHeight: 800
        color: GreeterTheme.bg
        visible: true

        GreeterFace {
            anchors.fill: parent
            screen: preview.screen
            auth: host.auth
        }
    }
}

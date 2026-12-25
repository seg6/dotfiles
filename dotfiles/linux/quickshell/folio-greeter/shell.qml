pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

ShellRoot {
    id: root

    GreeterAuth {
        id: auth
    }

    Loader {
        id: view
        Component.onCompleted: {
            const target = auth.demoMode || Quickshell.env("FOLIO_GREETER_FLOATING") === "1"
                ? Qt.resolvedUrl("GreeterPreview.qml")
                : Qt.resolvedUrl("GreeterWindow.qml");
            setSource(target, { auth: auth });
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Macos

// Asks for what macOS only gives on request. Each is asked for at most once a
// day, so a shell that restarts does not nag.
Scope {
    id: grants
    readonly property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
    property var asked: ({})
    function ask(name: string, granted: bool, request): void {
        if (granted || asked[name] === today)
            return;
        const next = Object.assign({}, asked);
        next[name] = today;
        asked = next;
        record.setText(JSON.stringify(asked));
        request();
    }
    function askAll(): void {
        ask("accessibility", MacPermissions.accessibility, () => MacPermissions.requestAccessibility());
        // There is no prompt for this one, System Settings opens instead.
        ask("fullDiskAccess", MacPermissions.fullDiskAccess, () => MacPermissions.requestFullDiskAccess());
    }
    FileView {
        id: record
        path: Quickshell.statePath("grants-asked.json")
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                grants.asked = JSON.parse(text()) || {};
            } catch (_) {
                grants.asked = {};
            }
            start.restart();
        }
        onLoadFailed: start.restart()
    }
    Timer {
        id: start
        interval: 3000
        onTriggered: grants.askAll()
    }
}

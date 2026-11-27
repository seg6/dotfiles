pragma Singleton
import QtQuick
import Quickshell.Macos

// What other applications have to say. macOS keeps Notification Centre to
// itself, so these are read from its store as they arrive, which needs full
// disk access. The system still shows its own banners alongside.
QtObject {
    id: notices
    property bool quiet: false
    property var history: []
    property int missed: 0
    readonly property var live: server.trackedNotifications
    // macOS does not say how urgent a notification is.
    function critical(note): bool {
        return false;
    }
    function clear(): void {
        history = [];
        missed = 0;
    }
    function forget(index: int): void {
        history = history.filter((_, i) => i !== index);
    }
    property MacNotificationServer server: MacNotificationServer {
        onNotification: notification => {
            notices.history = [{
                    app: notification.appName || "notification",
                    summary: notification.summary,
                    body: notification.body,
                    icon: notification.appIcon,
                    time: Date.now(),
                    critical: false
                }].concat(notices.history).slice(0, 40);
            notification.tracked = !notices.quiet;
            if (!notification.tracked)
                notices.missed++;
        }
    }
}

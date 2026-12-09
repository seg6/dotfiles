pragma Singleton
import QtQuick
import Quickshell

QtObject {
    readonly property var list: DesktopEntries.applications.values.filter(entry => !entry.noDisplay).map(entry => ({
                id: entry.id,
                name: entry.name,
                detail: String(entry.genericName || entry.comment || "").toLowerCase(),
                words: [entry.genericName, entry.comment].concat(Array.from(entry.keywords ?? [])).filter(w => !!w).join(" "),
                entry: entry
            }))
    readonly property var settings: []
}

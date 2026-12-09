pragma Singleton
import QtQuick
import Quickshell
import "Catalog.js" as Catalog

QtObject {
    readonly property var list: DesktopEntries.applications.values.filter(entry => !entry.noDisplay).map(entry => {
        const known = Catalog.apps[entry.id] ?? {};
        const shelves = Array.from(entry.categories ?? []).map(c => String(c).split(".").pop().replace(/-/g, " "));
        return {
            id: entry.id,
            name: known.name ?? entry.name,
            detail: known.detail ?? "",
            words: [known.words ?? ""].concat(Array.from(entry.keywords ?? []), shelves).join(" ").trim(),
            entry: entry
        };
    })
    readonly property var settings: Catalog.panes
}

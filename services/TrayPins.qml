pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Tray icon pin state and order (saved as JSON in Quickshell's state directory)
//
//   pinned: Ids of pinned items (display order)
//   order : Ids of unpinned items (display order). Items not listed go last, in SystemTray order
//
// Items are identified by their StatusNotifierItem Id (a fixed per-app identifier per the spec).
// Apps whose Id changes on every launch lose their pin when restarted.
// Ids of apps that aren't running stay in the lists, so they return to the same place next time they start
Singleton {
    id: root

    readonly property var pinned: adapter.pinned
    readonly property var order: adapter.order

    function keyOf(item): string {
        return item?.id ?? "";
    }

    function isPinned(item): bool {
        return pinned.includes(keyOf(item));
    }

    // Sort unpinned items in order
    function sortHidden(items: var): var {
        const rank = i => {
            const k = order.indexOf(keyOf(i));
            return k < 0 ? 1e6 + items.indexOf(i) : k;
        };
        return items.filter(i => !isPinned(i)).sort((a, b) => rank(a) - rank(b));
    }

    // Sort pinned items in pinned order (excluding apps that aren't running)
    function sortPinned(items: var): var {
        return pinned.map(id => items.find(i => keyOf(i) === id)).filter(i => !!i);
    }

    function toggle(item) {
        const key = keyOf(item);
        if (!key) return;
        const list = Array.from(adapter.pinned);
        const i = list.indexOf(key);
        if (i >= 0) list.splice(i, 1);
        else list.push(key);
        adapter.pinned = list;
        file.writeAdapter();
    }

    // Save the new order of the visible items (the result of a drag & drop).
    // Ids of apps that aren't running stay toward the end of the original lists
    function setOrder(pinnedIds: var, hiddenIds: var) {
        const shown = new Set(pinnedIds.concat(hiddenIds));
        adapter.pinned = pinnedIds.concat(Array.from(adapter.pinned).filter(id => !shown.has(id)));
        adapter.order = hiddenIds.concat(Array.from(adapter.order).filter(id => !shown.has(id)));
        file.writeAdapter();
    }

    FileView {
        id: file
        path: Quickshell.statePath("tray.json")
        watchChanges: true
        onFileChanged: reload()
        // The file doesn't exist on first run, so create it empty
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound) writeAdapter();
        }

        JsonAdapter {
            id: adapter
            property list<string> pinned: []
            property list<string> order: []
        }
    }
}

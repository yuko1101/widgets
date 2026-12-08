pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Notification daemon (org.freedesktop.Notifications)
//
// - history: every notification that has not been dismissed (newest first)
// - popups : notifications currently shown as toasts. They leave this list after their
//            timeout but stay in history until dismissed
// - dnd    : Do Not Disturb. New notifications go to history only (critical ones still pop up)
// - log    : every notification ever received (newest first, capped at logLimit), including
//            dismissed ones. Plain snapshots, persisted to notification-log.json. Their actions
//            still work while the original notification is alive (liveOf())
//
// Only one notification server can own the D-Bus name. If another daemon (mako, dunst,
// another shell, …) is running, it keeps the name and this one stays idle.
Singleton {
    id: root

    readonly property var history: Array.from(server.trackedNotifications.values).reverse()
    property var popups: []
    property int unread: 0

    // Arrival time per notification id (Notification itself has no timestamp)
    property var times: ({})
    function timeOf(n): real {
        return n ? (times[n.id] ?? Date.now()) : Date.now();
    }

    readonly property bool dnd: state.dnd
    function setDnd(on: bool) {
        state.dnd = on;
        file.writeAdapter();
    }

    // Default toast duration when the app does not specify one (ms)
    readonly property int defaultTimeout: 5000

    function timeoutOf(n): int {
        if (n.urgency === NotificationUrgency.Critical) return 0;   // stays until closed
        return n.expireTimeout > 0 ? n.expireTimeout : defaultTimeout;
    }

    function hidePopup(n) {
        popups = popups.filter(p => p !== n);
        if (n.transient) n.dismiss();   // transient notifications are not kept in history
    }

    function dismiss(n) {
        hidePopup(n);
        n.dismiss();
    }

    function clearAll() {
        for (const n of Array.from(server.trackedNotifications.values)) n.dismiss();
        popups = [];
        unread = 0;
    }

    function markRead() {
        unread = 0;
    }

    // ---- Received log ----
    readonly property int logLimit: 200
    property var log: []
    // Entry key → Notification, for entries whose notification is still alive
    property var live: ({})

    function liveOf(entry) {
        return entry ? (live[entry.key] ?? null) : null;
    }

    // Image values that only exist while the notification is alive (image://qsimage/…) are
    // not kept; theme icons and file paths are
    function keepableImage(src): string {
        if (!src) return "";
        return src.startsWith("image://") && !src.startsWith("image://icon/") ? "" : src;
    }

    function addToLog(n) {
        const time = times[n.id] ?? Date.now();
        const entry = {
            key: `${time}-${n.id}`,
            id: n.id,
            time: time,
            appName: n.appName ?? "",
            appIcon: n.appIcon ?? "",
            image: keepableImage(n.image),
            summary: n.summary ?? "",
            body: n.body ?? "",
            urgency: n.urgency,
            actions: Array.from(n.actions ?? []).map(a => ({ identifier: a.identifier, text: a.text }))
        };
        log = [entry].concat(log).slice(0, logLimit);
        setLive(entry.key, n);
        n.closed.connect(() => setLive(entry.key, null));
        saveLog.restart();
    }

    function setLive(key, n) {
        const m = Object.assign({}, live);
        if (n) m[key] = n; else delete m[key];
        live = m;
    }

    function removeFromLog(entry) {
        log = log.filter(e => e.key !== entry.key);
        saveLog.restart();
    }

    function clearLog() {
        log = [];
        saveLog.restart();
    }

    // Invoke an action of a log entry, if its notification is still alive
    function invokeLogged(entry, identifier) {
        const n = liveOf(entry);
        if (!n) return;
        const a = n.actions.find(a => a.identifier === identifier);
        if (a) a.invoke();
        dismiss(n);
    }

    // Default action (clicking the notification body)
    function activate(n) {
        const def = n.actions.find(a => a.identifier === "default");
        if (def) def.invoke();
        dismiss(n);
    }

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true

        onNotification: n => {
            n.tracked = true;
            root.times[n.id] = Date.now();
            root.unread++;
            root.addToLog(n);
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.popups = [n].concat(root.popups.filter(p => p !== n));
            // Drop it from the toasts when the app closes it or it is dismissed elsewhere
            n.closed.connect(() => {
                root.popups = root.popups.filter(p => p !== n);
            });
        }
    }

    // ---- Persisted log ----
    FileView {
        id: logFile
        path: Quickshell.statePath("notification-log.json")
        printErrors: false   // missing on first run
        property bool merged: false   // setText() can fire onLoaded again: merge only once
        onLoaded: {
            if (merged) return;
            merged = true;
            try {
                const saved = JSON.parse(text());
                if (Array.isArray(saved)) root.log = saved.concat(root.log).slice(0, root.logLimit);
            } catch (e) {}
            root.relink();
        }
        onLoadFailed: {
            merged = true;
            root.relink();
        }
    }
    Timer {
        id: saveLog
        interval: 1000
        // Wait for the saved log to be merged, or it would be overwritten
        onTriggered: logFile.merged ? logFile.setText(JSON.stringify(root.log)) : restart()
    }

    // After a reload, notifications kept by keepOnReload are not announced again: find their
    // log entries so their actions keep working
    function relink() {
        for (const n of Array.from(server.trackedNotifications.values)) {
            const e = log.find(e => e.id === n.id && e.summary === (n.summary ?? "") && !live[e.key]);
            if (e) {
                setLive(e.key, n);
                n.closed.connect(() => setLive(e.key, null));
            }
        }
    }

    // ---- Persisted state (Do Not Disturb) ----
    FileView {
        id: file
        path: Quickshell.statePath("notifications.json")
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound) writeAdapter();
        }

        JsonAdapter {
            id: state
            property bool dnd: false
        }
    }
}

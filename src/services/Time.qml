pragma Singleton

import QtQuick
import Quickshell

// Wall-clock time for the clock and relative timestamps
//
// Quickshell's SystemClock waits for the next minute with a QTimer, which runs on the
// monotonic clock. That clock stops while the system is suspended, so after waking up the
// time stayed stale until the remaining interval had passed (up to a minute). Here a short
// timer re-reads the wall clock instead, and the properties only change when their value
// does, so bindings are not re-evaluated (and the bar not redrawn) more than before.
//
// - minute: the current time, updated when the minute changes
// - second: the current time, updated every second (bind to it only while seconds are shown)
Singleton {
    id: root

    property date minute: new Date()
    property date second: new Date()

    function refresh() {
        const now = new Date();
        if (Math.floor(now.getTime() / 1000) !== Math.floor(second.getTime() / 1000)) second = now;
        // Also catches clock / time zone changes that keep the same minute count
        if (now.getMinutes() !== minute.getMinutes() || Math.abs(now - minute) >= 60000) minute = now;
    }

    Timer {
        // Checking twice a second keeps updates within half a second of the real change
        interval: 500
        repeat: true
        running: true
        onTriggered: root.refresh()
    }
}

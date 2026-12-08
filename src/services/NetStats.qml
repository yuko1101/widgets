pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Computes download / upload speed from /proc/net/dev (any Linux)
//
// Sums only physical NICs (those with /sys/class/net/<if>/device).
// Including VPN tunnels (wg0, tun0, CloudflareWARP, …) would count the same traffic
// on both the tunnel and the physical NIC. docker / bridge / lo are excluded as well
Singleton {
    id: root

    property real down: 0   // bytes/s
    property real up: 0     // bytes/s
    property var interfaces: []   // Names of the physical NICs being summed
    readonly property bool available: interfaces.length > 0

    property real _lastRx: -1
    property real _lastTx: -1
    property real _lastTime: 0

    // ---- Physical NIC list (refreshed periodically for USB adapters being plugged in / out) ----
    Process {
        id: listIfaces
        command: ["sh", "-c", "for i in /sys/class/net/*; do [ -e \"$i/device\" ] && echo \"${i##*/}\"; done"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const list = text.split("\n").map(s => s.trim()).filter(s => s.length > 0);
                if (JSON.stringify(list) !== JSON.stringify(root.interfaces)) {
                    root.interfaces = list;
                    root._lastRx = -1;   // Reset the deltas when the set of interfaces changes
                }
            }
        }
    }
    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: listIfaces.running = true
    }

    // ---- Rate measurement ----
    Timer {
        interval: 1000
        running: root.available
        repeat: true
        triggeredOnStart: true
        onTriggered: netdev.reload()
    }

    FileView {
        id: netdev
        path: "/proc/net/dev"
        onLoaded: {
            let rx = 0, tx = 0;
            for (const line of text().split("\n").slice(2)) {
                const i = line.indexOf(":");
                if (i < 0) continue;
                const name = line.slice(0, i).trim();
                if (!root.interfaces.includes(name)) continue;
                const f = line.slice(i + 1).trim().split(/\s+/).map(Number);
                rx += f[0];
                tx += f[8];
            }
            const now = Date.now();
            if (root._lastRx >= 0) {
                const dt = (now - root._lastTime) / 1000;
                if (dt > 0) {
                    // Avoid negative values when counters reset (e.g. an interface is recreated)
                    root.down = Math.max(0, (rx - root._lastRx) / dt);
                    root.up = Math.max(0, (tx - root._lastTx) / dt);
                }
            }
            root._lastRx = rx;
            root._lastTx = tx;
            root._lastTime = now;
        }
    }

    // Formats e.g. 1536 → "1.5 KB/s". Returns { value, unit }
    function format(bps: real): var {
        const units = ["B/s", "KB/s", "MB/s", "GB/s"];
        let v = bps, u = 0;
        while (v >= 1000 && u < units.length - 1) { v /= 1024; u++; }
        return { value: v < 10 && u > 0 ? v.toFixed(1) : Math.round(v).toString(), unit: units[u] };
    }
}

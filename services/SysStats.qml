pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// CPU / memory usage from /proc (any Linux)
Singleton {
    id: root

    property real cpu: 0       // 0..1
    property real memory: 0    // 0..1
    property real memUsedGiB: 0
    property real memTotalGiB: 0

    property var _lastIdle: 0
    property var _lastTotal: 0

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const line = text().split("\n")[0];
            const v = line.trim().split(/\s+/).slice(1).map(Number);
            const idle = v[3] + (v[4] ?? 0);
            const total = v.reduce((a, b) => a + b, 0);
            const dt = total - root._lastTotal;
            if (root._lastTotal > 0 && dt > 0)
                root.cpu = 1 - (idle - root._lastIdle) / dt;
            root._lastIdle = idle;
            root._lastTotal = total;
        }
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const t = text();
            const get = k => Number((t.match(new RegExp("^" + k + ":\\s+(\\d+)", "m")) ?? [0, 0])[1]);
            const total = get("MemTotal");
            const avail = get("MemAvailable");
            if (total > 0) {
                root.memory = (total - avail) / total;
                root.memUsedGiB = (total - avail) / 1048576;
                root.memTotalGiB = total / 1048576;
            }
        }
    }
}

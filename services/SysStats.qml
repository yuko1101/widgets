pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// CPU / memory usage from /proc and CPU temperature from /sys (any Linux)
Singleton {
    id: root

    property real cpu: 0       // 0..1
    property real memory: 0    // 0..1
    property real memUsedGiB: 0
    property real memTotalGiB: 0

    // CPU temperature (°C). tempAvailable is false when no sensor is found
    property real temp: 0
    property string tempPath: ""
    readonly property bool tempAvailable: tempPath !== ""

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
            if (root.tempAvailable) tempFile.reload();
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

    // ---- CPU temperature ----
    // Look for the CPU sensor in priority order:
    //   Intel coretemp (Package id 0) → AMD k10temp / zenpower (Tdie, Tctl) → ARM cpu_thermal, …
    //   → thermal_zone x86_pkg_temp → ACPI acpitz (last, since it may be the motherboard temperature)
    Process {
        running: true
        command: ["sh", "-c", `
            for name in coretemp k10temp zenpower cpu_thermal soc_thermal; do
              for h in /sys/class/hwmon/hwmon*; do
                [ "$(cat "$h/name" 2>/dev/null)" = "$name" ] || continue
                for want in "Package id 0" Tdie Tctl; do
                  for l in "$h"/temp*_label; do
                    [ "$(cat "$l" 2>/dev/null)" = "$want" ] && { echo "\${l%_label}_input"; exit; }
                  done
                done
                [ -e "$h/temp1_input" ] && { echo "$h/temp1_input"; exit; }
              done
            done
            for z in /sys/class/thermal/thermal_zone*; do
              [ "$(cat "$z/type" 2>/dev/null)" = x86_pkg_temp ] && { echo "$z/temp"; exit; }
            done
            for h in /sys/class/hwmon/hwmon*; do
              [ "$(cat "$h/name" 2>/dev/null)" = acpitz ] && [ -e "$h/temp1_input" ] && { echo "$h/temp1_input"; exit; }
            done`]
        stdout: StdioCollector {
            onStreamFinished: root.tempPath = text.trim()
        }
    }

    FileView {
        id: tempFile
        path: root.tempPath
        onLoaded: {
            const v = Number(text().trim());
            if (!isNaN(v)) root.temp = v / 1000;   // millidegrees → °C
        }
    }
}

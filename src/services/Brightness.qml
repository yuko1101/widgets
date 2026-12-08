pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screen brightness (built-in display backlight)
//
// - Read: /sys/class/backlight/<device>/{brightness,max_brightness}
// - Write: writing to sysfs needs root, so call systemd-logind's
//   Session.SetBrightness (no privileges needed for the active session's user) via busctl.
//   Same mechanism as brightnessctl and similar tools
// External monitors (DDC/CI) are not supported
Singleton {
    id: root

    property string device: ""
    property real max: 0
    property real raw: 0
    readonly property bool available: device !== "" && max > 0
    readonly property real value: available ? raw / max : 0   // 0..1

    // Keep a floor so the screen never goes completely dark
    readonly property real minValue: 0.01

    function set(v: real) {
        if (!available) return;
        const target = Math.round(Math.max(minValue, Math.min(1, v)) * max);
        raw = target;   // Update the display first (don't wait for sysfs to be re-read)
        setter.command = ["busctl", "call", "org.freedesktop.login1",
                          "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session",
                          "SetBrightness", "ssu", "backlight", device, String(target)];
        setter.running = true;
    }

    // Find the backlight device (prefer firmware / platform over raw, by convention)
    Process {
        running: true
        command: ["sh", "-c", `
            for t in firmware platform raw; do
              for b in /sys/class/backlight/*; do
                [ "$(cat "$b/type" 2>/dev/null)" = "$t" ] && { basename "$b"; exit; }
              done
            done`]
        stdout: StdioCollector {
            onStreamFinished: root.device = text.trim()
        }
    }

    Process {
        id: setter
    }

    FileView {
        id: maxFile
        path: root.device ? `/sys/class/backlight/${root.device}/max_brightness` : ""
        onLoaded: root.max = Number(text().trim()) || 0
    }

    // Also follow changes made by other tools or keyboard keys (sysfs has no inotify, so poll it)
    FileView {
        id: rawFile
        path: root.device ? `/sys/class/backlight/${root.device}/brightness` : ""
        onLoaded: {
            if (!setter.running) root.raw = Number(text().trim()) || 0;
        }
    }
    Timer {
        interval: 1000
        running: root.available
        repeat: true
        onTriggered: rawFile.reload()
    }
}

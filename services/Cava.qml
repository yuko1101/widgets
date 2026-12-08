pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Audio spectrum from cava (reads the PipeWire output monitor)
//
// One cava process is shared by every visualizer. It only runs while something shows the
// spectrum: call acquire() when a visualizer becomes visible and release() when it goes away.
// It always runs at 60 fps: cava reads the rate only at startup, and restarting it to switch
// rates made visualizers freeze for a moment and reset its auto-sensitivity. Small visualizers
// can sample the values at a lower rate themselves (see MiniSpectrum).
//
// values always has `bars` bands; bands(n) groups them for smaller visualizers.
// If cava is not installed, `available` is false and visualizers hide themselves.
Singleton {
    id: root

    readonly property int bars: 28
    property var values: []        // 0..1 per bar, low → high frequencies
    property bool available: false

    property int users: 0
    readonly property int framerate: 60

    function acquire() { users++; }
    function release() { users = Math.max(0, users - 1); }

    // Group the bands into n bars (peak of each group, so small visualizers stay lively).
    // The lowest bands are skipped: they are mostly constant bass and would pin the first bar
    function bands(n: int): var {
        const v = values;
        if (v.length === 0) return new Array(n).fill(0);
        const start = Math.floor(v.length / 10);
        const size = (v.length - start) / n;
        const out = [];
        for (let i = 0; i < n; i++) {
            let peak = 0;
            for (let j = Math.floor(start + i * size); j < Math.floor(start + (i + 1) * size); j++)
                peak = Math.max(peak, v[j] ?? 0);
            out.push(peak);
        }
        return out;
    }

    onUsersChanged: if (users === 0) values = []

    // Is cava on PATH?
    Process {
        running: true
        command: ["sh", "-c", "command -v cava"]
        onExited: code => root.available = code === 0
    }

    Process {
        id: cava
        running: root.available && root.users > 0
        // Write a config to the runtime dir and run cava with raw ASCII output:
        // one line per frame, values 0..100 separated by ';'
        command: ["sh", "-c", `
            cfg="$XDG_RUNTIME_DIR/widgets-cava.conf"
            cat > "$cfg" <<EOF
[general]
bars = ${root.bars}
framerate = ${root.framerate}
autosens = 1
[input]
method = pipewire
source = auto
[output]
method = raw
channels = mono
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100
bar_delimiter = 59
frame_delimiter = 10
[smoothing]
noise_reduction = 70
EOF
            exec cava -p "$cfg"`]
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(";").filter(s => s.length > 0).map(s => Number(s) / 100);
                if (v.length > 0) root.values = v;
            }
        }
        onRunningChanged: if (!running) root.values = []
    }
}

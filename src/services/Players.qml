pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// MPRIS players and which one the bar / media panel shows
//
// active: the player the user picked in the media panel if it still exists,
//         otherwise the one that is playing, otherwise the first one
Singleton {
    id: root

    readonly property var list: Mpris.players.values
    property var selected: null
    readonly property var active: (selected && list.includes(selected)) ? selected
                                : (list.find(p => p.isPlaying) ?? list[0] ?? null)

    function select(player) {
        selected = player;
    }

    // "1:05" / "1:02:03"
    function formatTime(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, sec = s % 60;
        const mm = h > 0 ? String(m).padStart(2, "0") : String(m);
        return (h > 0 ? `${h}:` : "") + `${mm}:${String(sec).padStart(2, "0")}`;
    }
}

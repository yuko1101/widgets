import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs.config
import qs.components

// MPRIS: shows the playing player
// Left-click: play/pause  Right-click: next track  Scroll: previous/next
Chip {
    id: root

    readonly property var player: {
        const ps = Mpris.players.values;
        return ps.find(p => p.isPlaying) ?? ps[0] ?? null;
    }
    readonly property string label: {
        if (!player) return "";
        const t = player.trackTitle ?? "";
        const a = player.trackArtist ?? "";
        return a ? `${t} — ${a}` : t;
    }

    visible: !!player && label.length > 0
    highlighted: player?.isPlaying ?? false

    onClicked: m => {
        if (!player) return;
        if (m.button === Qt.RightButton && player.canGoNext) player.next();
        else if (m.button === Qt.MiddleButton && player.canGoPrevious) player.previous();
        else if (player.canTogglePlaying) player.togglePlaying();
    }
    onWheel: w => {
        if (!player) return;
        if (w.angleDelta.y < 0 && player.canGoNext) player.next();
        else if (w.angleDelta.y > 0 && player.canGoPrevious) player.previous();
    }

    Icon {
        parts: root.player?.isPlaying ? Icons.pause() : Icons.play()
        color: Theme.accent
        size: Theme.iconSize - 1
    }
    Label {
        text: root.label
        Layout.maximumWidth: 220
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.media

// MPRIS: shows the active player (Players.active)
// Left-click: open the media panel  Middle-click: play/pause  Right-click: next track
// Scroll: previous/next
Chip {
    id: root

    required property var window

    readonly property var player: Players.active
    readonly property string label: {
        if (!player) return "";
        const t = player.trackTitle ?? "";
        const a = player.trackArtist ?? "";
        return a ? `${t} — ${a}` : t;
    }

    visible: !!player && label.length > 0
    highlighted: player?.isPlaying ?? false
    opensMenu: true

    onClicked: m => {
        if (!player) return;
        if (m.button === Qt.RightButton) { if (player.canGoNext) player.next(); }
        else if (m.button === Qt.MiddleButton) { if (player.canTogglePlaying) player.togglePlaying(); }
        else panel.toggle();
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

    MediaPanel {
        id: panel
        anchorItem: root
        ownerWindow: root.window
    }
}

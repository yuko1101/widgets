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

    // While playing: a small live spectrum (needs cava); otherwise the play / pause icon
    readonly property bool spectrumOn: visible && Cava.available && (player?.isPlaying ?? false)

    property bool holdingCava: false
    function syncCava() {
        if (spectrumOn && !holdingCava) { Cava.acquire(); holdingCava = true; }
        else if (!spectrumOn && holdingCava) { Cava.release(); holdingCava = false; }
    }
    onSpectrumOnChanged: syncCava()
    Component.onCompleted: syncCava()
    Component.onDestruction: if (holdingCava) Cava.release()

    // Costs about 8% of one core while playing (measured): mostly Qt redrawing the bar on each
    // cava frame. Drawing it in a separate small surface only saved ~1 point, so it stays here
    Item {
        implicitWidth: root.spectrumOn ? spectrum.implicitWidth : Theme.iconSize - 1
        implicitHeight: Theme.iconSize - 1

        Icon {
            anchors.centerIn: parent
            visible: !root.spectrumOn
            parts: root.player?.isPlaying ? Icons.pause() : Icons.play()
            color: Theme.accent
            size: Theme.iconSize - 1
        }
        MiniSpectrum {
            id: spectrum
            anchors.centerIn: parent
            visible: root.spectrumOn
            count: 5
        }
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

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.config
import qs.components

// Volume of the PipeWire default output
// Hover: icon → volume (%)  Click: toggle mute
Chip {
    id: root
    padding: 2   // Wi-Fi, brightness and volume sit tightly together

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false

    visible: !!sink

    PwObjectTracker { objects: [root.sink] }

    onClicked: if (sink?.audio) sink.audio.muted = !muted

    spacing: 1

    // Same "icon + vertical bar on the right" as CPU / memory. While hovered, the icon switches to the volume (%)
    ValueIcon {
        parts: Icons.volume(root.volume, root.muted)
        value: root.volume
        showValue: root.hovered
        color: root.muted ? Theme.textFaint : Theme.text
    }
    LevelBar {
        value: root.volume
        fillColor: root.muted ? Theme.textDim : Theme.accent
    }
}

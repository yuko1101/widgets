import QtQuick
import qs.config
import qs.services

// Small spectrum visualizer (a few bars growing from the middle), fed by the shared Cava service.
// The owner is responsible for Cava.acquire() / release() while it is shown.
//
// Sizes are multiples of 0.8 so bars land on whole physical pixels at 1.25 scale
// (2.4 → 3 px wide, 1.6 → 2 px gap).
Item {
    id: root

    property int count: 5
    property color color: Theme.accent
    property real barWidth: 2.4
    property real gap: 1.6

    // Sample rate. cava runs at 60 fps for the media panel; the bar only needs about half, and
    // every update redraws the whole bar window, so sample on a timer instead of binding to
    // Cava.values. No height animation either: it would keep the window redrawing at the
    // display refresh rate (cava already smooths the values)
    property int sampleRate: 30
    property var levels: []

    Timer {
        interval: Math.round(1000 / root.sampleRate)
        repeat: true
        running: root.visible
        onTriggered: root.levels = Cava.bands(root.count)
    }
    onVisibleChanged: if (!visible) levels = []

    implicitWidth: count * barWidth + (count - 1) * gap
    implicitHeight: 12

    Repeater {
        model: root.count
        delegate: Rectangle {
            required property int index
            x: index * (root.barWidth + root.gap)
            width: root.barWidth
            height: Math.max(root.barWidth, (root.levels[index] ?? 0) * root.height)
            y: (root.height - height) / 2
            radius: width / 2
            color: root.color
        }
    }
}

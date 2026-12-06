import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// Download / upload speed (top: ↓ receive, bottom: ↑ send)
// Fixed widths for value and unit so the bar does not jitter as values change
Chip {
    id: root

    visible: NetStats.available
    interactive: false
    padding: 6

    // Highlight as "active" above this rate (bytes/s)
    readonly property real activeThreshold: 1024

    TextMetrics {
        id: valueMetrics
        font.family: Theme.monoFamily
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.DemiBold
        text: "999"
    }
    TextMetrics {
        id: unitMetrics
        font.family: Theme.monoFamily
        font.pixelSize: Theme.fontSizeSmall - 2
        text: "KB/s"
    }

    component Rate: RowLayout {
        id: rate
        property real bps: 0
        property var icon: []
        property color activeColor: Theme.accent
        readonly property bool active: bps >= root.activeThreshold
        readonly property var formatted: NetStats.format(bps)
        spacing: 3

        Icon {
            parts: rate.icon
            size: 9
            strokeWidth: 3
            color: rate.active ? rate.activeColor : Theme.textFaint
        }
        Text {
            Layout.preferredWidth: Math.ceil(valueMetrics.advanceWidth)
            horizontalAlignment: Text.AlignRight
            text: rate.formatted.value
            font: valueMetrics.font
            color: rate.active ? Theme.text : Theme.textDim
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
        }
        Text {
            Layout.preferredWidth: Math.ceil(unitMetrics.advanceWidth)
            text: rate.formatted.unit
            font: unitMetrics.font
            color: Theme.textDim
        }
    }

    ColumnLayout {
        spacing: -3

        Rate {
            bps: NetStats.down
            icon: Icons.arrowDown()
            activeColor: Theme.accent
        }
        Rate {
            bps: NetStats.up
            icon: Icons.arrowUp()
            activeColor: Theme.good
        }
    }
}

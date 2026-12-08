import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// Download / upload speed (top: ↓ receive, bottom: ↑ send)
//
// Click toggles the values (same as CPU / RAM). Even when closed, show them while hovered.
// Normally just arrows (lit while active); when open, the values slide out
// Fixed widths for value and unit so the bar does not jitter as values change
Chip {
    id: root

    visible: NetStats.available
    padding: 6

    // Click pins the values open; even when not pinned, show them while hovered
    property bool expanded: false
    onClicked: expanded = !expanded
    readonly property bool showValues: expanded || hovered

    // Highlight as "active" above this rate (bytes/s)
    readonly property real activeThreshold: 1024

    TextMetrics {
        id: valueMetrics
        font.family: Theme.monoFamily
        font.pixelSize: Theme.fontSizeSmall - 3
        font.weight: Font.DemiBold
        text: "999"
    }
    TextMetrics {
        id: unitMetrics
        font.family: Theme.monoFamily
        font.pixelSize: Theme.fontSizeSmall - 4
        text: "KB/s"
    }

    component Rate: RowLayout {
        id: rate
        property real bps: 0
        property var icon: []
        property color activeColor: Theme.accent
        readonly property bool active: bps >= root.activeThreshold
        readonly property var formatted: NetStats.format(bps)
        spacing: 0

        Icon {
            parts: rate.icon
            size: 6
            strokeWidth: 3.5
            color: rate.active ? rate.activeColor : Theme.textFaint
        }

        // Value and unit. Slide open from zero width
        Item {
            id: reveal
            readonly property real fullWidth: Math.ceil(values.implicitWidth) + 3
            clip: true
            implicitHeight: values.implicitHeight
            Layout.preferredWidth: root.showValues ? fullWidth : 0
            opacity: root.showValues ? 1 : 0
            Behavior on Layout.preferredWidth { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.animMed } }

            RowLayout {
                id: values
                x: 3
                spacing: 3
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
        }
    }

    ColumnLayout {
        spacing: -2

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

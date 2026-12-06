import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// CPU / memory usage rings
// Hover: icon → usage (%)  Click: toggle detailed labels
Chip {
    id: root

    property bool expanded: false
    onClicked: expanded = !expanded
    padding: 6

    function levelColor(v: real): color {
        return v > 0.85 ? Theme.danger : v > 0.6 ? Theme.warn : Theme.accent;
    }

    component Stat: RowLayout {
        id: stat
        property string label
        property real value
        property string detail
        property var icon: []
        spacing: 1

        // Normally the icon; crossfades to the usage (%) while hovered
        ValueIcon {
            parts: stat.icon
            value: stat.value
            showValue: root.hovered
        }
        LevelBar {
            value: stat.value
            fillColor: root.levelColor(stat.value)
        }
        ColumnLayout {
            visible: root.expanded
            spacing: -3
            Label { text: stat.label; font.pixelSize: Theme.fontSizeSmall - 1; color: Theme.textDim }
            Label { text: stat.detail; mono: true; font.pixelSize: Theme.fontSizeSmall }
        }
    }

    Stat {
        label: "CPU"
        icon: Icons.cpu()
        value: SysStats.cpu
        detail: `${Math.round(SysStats.cpu * 100)}%`
    }
    Stat {
        label: "RAM"
        icon: Icons.memory()
        value: SysStats.memory
        detail: `${SysStats.memUsedGiB.toFixed(1)}/${Math.round(SysStats.memTotalGiB)}G`
    }
}

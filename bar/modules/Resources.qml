import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// CPU / memory usage / CPU temperature
// Hover: icon → value  Click: toggle detailed labels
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
        property string valueText: Math.round(value * 100)   // Text shown instead of the icon while hovered
        spacing: 1

        // Normally the icon; crossfades to the usage (%) while hovered
        ValueIcon {
            parts: stat.icon
            value: stat.value
            text: stat.valueText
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
    // CPU temperature (right after CPU). Maps 30–100°C to 0–1 for the bar and color (orange around 72°C, red around 90°C)
    Stat {
        visible: SysStats.tempAvailable
        label: "TEMP"
        readonly property real level: Math.max(0, Math.min(1, (SysStats.temp - 30) / 70))
        icon: Icons.flame(level)
        value: level
        valueText: Math.round(SysStats.temp)
        detail: `${Math.round(SysStats.temp)}°C`
    }
    Stat {
        label: "RAM"
        icon: Icons.memory()
        value: SysStats.memory
        detail: `${SysStats.memUsedGiB.toFixed(1)}/${Math.round(SysStats.memTotalGiB)}G`
    }
}

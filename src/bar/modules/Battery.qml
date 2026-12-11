import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.config
import qs.components

// UPower battery (hidden automatically on desktops)
// Shows the charge as a ring, with a bolt inside while on AC power. Hover for details
Chip {
    id: root

    readonly property var dev: UPower.displayDevice
    readonly property real pct: {
        const p = dev?.percentage ?? 0;
        return p <= 1 ? p * 100 : p;
    }
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging
                                  || dev?.state === UPowerDeviceState.FullyCharged
    readonly property color levelColor: charging ? Theme.good
                                      : pct <= 15 ? Theme.danger
                                      : pct <= 30 ? Theme.warn
                                      : Theme.text

    visible: dev?.isLaptopBattery ?? false
    interactive: false
    hoverable: true
    padding: 6

    Ring {
        implicitWidth: 12
        implicitHeight: 12
        value: root.pct / 100
        color: root.levelColor

        Icon {
            anchors.centerIn: parent
            parts: Icons.bolt()
            size: 8
            color: root.levelColor
            opacity: root.charging ? 1 : 0
            scale: root.charging ? 1 : 0.5
            Behavior on opacity { NumberAnimation { duration: Theme.animMed } }
            Behavior on scale { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutBack } }
        }
    }
    Label {
        mono: true
        text: `${Math.round(root.pct)}%`
        font.pixelSize: Theme.fontSizeSmall + 1
        color: root.charging ? Theme.good
             : root.pct <= 30 ? root.levelColor
             : Theme.text
    }

    BatteryPopover {
        anchorItem: root
        shown: root.hovered
    }
}

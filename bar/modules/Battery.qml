import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.config
import qs.components

// UPower battery (hidden automatically on desktops)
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

    Icon {
        parts: Icons.battery(root.pct, root.charging, root.levelColor, Theme.accentFg)
        color: root.levelColor
    }
    Label {
        mono: true
        text: `${Math.round(root.pct)}%`
        font.pixelSize: Theme.fontSizeSmall + 1
        color: root.levelColor
    }
}

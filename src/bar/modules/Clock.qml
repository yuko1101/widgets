import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components

Chip {
    id: root

    property bool showSeconds: false

    SystemClock {
        id: clock
        precision: root.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    onClicked: showSeconds = !showSeconds

    Label {
        mono: true
        text: Qt.formatDateTime(clock.date, root.showSeconds ? "HH:mm:ss" : "HH:mm")
        font.pixelSize: Theme.fontSize + 2
        font.weight: Font.Bold
    }

    Rectangle {
        implicitWidth: 4; implicitHeight: 4; radius: 2
        color: Theme.accent
    }

    Label {
        text: clock.date.toLocaleDateString(Qt.locale(), "M/d (ddd)")
        color: Theme.textDim
    }
}

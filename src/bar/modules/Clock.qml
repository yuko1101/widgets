import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

Chip {
    id: root

    property bool showSeconds: false

    // Time (not SystemClock): stays correct right after resuming from suspend
    readonly property date now: showSeconds ? Time.second : Time.minute

    onClicked: showSeconds = !showSeconds

    Label {
        mono: true
        text: Qt.formatDateTime(root.now, root.showSeconds ? "HH:mm:ss" : "HH:mm")
        font.pixelSize: Theme.fontSize + 2
        font.weight: Font.Bold
    }

    Rectangle {
        implicitWidth: 4; implicitHeight: 4; radius: 2
        color: Theme.accent
    }

    Label {
        text: root.now.toLocaleDateString(Qt.locale(), "M/d (ddd)")
        color: Theme.textDim
    }
}

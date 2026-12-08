import QtQuick
import qs.config

// Normally the icon; crossfades to the value while showValue is set
//
//   ValueIcon { parts: Icons.cpu(); value: 0.42; showValue: chip.hovered }
Item {
    id: root

    property var parts: []
    property real value: 0          // 0..1 → shown as 0..100
    property string text: Math.round(value * 100)   // Text to show (override to show something other than %, e.g. temperature)
    property bool showValue: false
    property real size: 16
    property color color: Theme.text
    property color dimColor: Theme.textFaint

    implicitWidth: size
    implicitHeight: size

    Icon {
        anchors.centerIn: parent
        parts: root.parts
        size: root.size
        color: root.color
        dimColor: root.dimColor
        opacity: root.showValue ? 0 : 1
        scale: root.showValue ? 0.6 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        Behavior on scale { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic } }
    }
    Text {
        anchors.centerIn: parent
        text: root.text
        font.family: Theme.monoFamily
        font.pixelSize: 10
        font.weight: Font.Bold
        color: root.color
        opacity: root.showValue ? 1 : 0
        scale: root.showValue ? 1 : 1.4
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        Behavior on scale { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic } }
    }
}

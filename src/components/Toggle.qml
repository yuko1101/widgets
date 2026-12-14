import QtQuick
import qs.config

// On / off switch
//
//   Toggle { checked: service.enabled; onToggled: service.enabled = !service.enabled }
Rectangle {
    id: root

    property bool checked: false
    signal toggled()

    implicitWidth: 36
    implicitHeight: 20
    radius: height / 2
    opacity: enabled ? 1 : 0.4
    color: checked ? Theme.accent : Theme.pressedColor
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Rectangle {
        width: 16
        height: 16
        radius: 8
        x: root.checked ? root.width - width - 2 : 2
        y: 2
        color: root.checked ? Theme.accentFg : Theme.text
        Behavior on x { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}

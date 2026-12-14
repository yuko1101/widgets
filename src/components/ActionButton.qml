import QtQuick
import qs.config

// Small text button for panels
//
//   ActionButton { text: "Connect"; primary: true; onClicked: … }
Rectangle {
    id: root

    property string text
    property bool primary: false   // accent-colored
    property bool danger: false    // red text, for the confirming click
    signal clicked()

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 28
    radius: 8
    opacity: enabled ? 1 : 0.4
    color: primary ? Theme.accent : mouse.containsMouse ? Theme.pressedColor : Theme.hoverColor
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Label {
        id: label
        anchors.centerIn: parent
        text: root.text
        font.pixelSize: Theme.fontSizeSmall + 1
        color: root.primary ? Theme.accentFg : root.danger ? Theme.danger : Theme.text
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

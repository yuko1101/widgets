import QtQuick
import QtQuick.Layouts
import qs.config

// Clickable chip that lights up on hover
Item {
    id: root

    default property alias content: layout.data
    property alias spacing: layout.spacing
    property real padding: 9
    property bool interactive: true
    property bool highlighted: false
    property bool opensMenu: false   // Whether clicking opens a menu (used for click handling while a menu is open)
    property color highlightColor: Theme.accentSoft
    readonly property bool hovered: mouse.containsMouse

    signal clicked(var mouse)
    signal wheel(var wheel)

    // Round fractional text widths up so following items don't land on half pixels
    implicitWidth: Math.ceil(layout.implicitWidth) + padding * 2
    implicitHeight: Theme.chipHeight

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius - Theme.islandPadding + 2
        color: mouse.pressed ? Theme.pressedColor
             : root.hovered && root.interactive ? Theme.hoverColor
             : root.highlighted ? root.highlightColor
             : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }

    RowLayout {
        id: layout
        anchors.centerIn: parent
        spacing: 6
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: m => root.clicked(m)
        onWheel: w => root.wheel(w)
    }
}

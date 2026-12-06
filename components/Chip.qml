import QtQuick
import QtQuick.Layouts
import qs.config

// Clickable chip that lights up on hover
//
// draggable: true detects left-button drags and emits dragStarted / dragMoved / dragFinished
// (positions are in window coordinates). clicked is not emitted after a drag
Item {
    id: root

    default property alias content: layout.data
    property alias spacing: layout.spacing
    property real padding: 9
    property bool interactive: true
    property bool highlighted: false
    property bool opensMenu: false   // Whether clicking opens a menu (used for click handling while a menu is open)
    property bool draggable: false
    property bool hoverable: false   // Not clickable, but still receives hover and scroll (when interactive: false)
    property color highlightColor: Theme.accentSoft
    readonly property bool hovered: mouse.containsMouse
    readonly property bool dragging: mouse.dragging

    signal clicked(var mouse)
    signal wheel(var wheel)
    signal dragStarted(point windowPos)
    signal dragMoved(point windowPos)
    signal dragFinished()

    // Round fractional text widths up so following items don't land on half pixels
    implicitWidth: Math.ceil(layout.implicitWidth) + padding * 2
    implicitHeight: Theme.chipHeight

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius - Theme.islandPadding + 2
        color: mouse.pressed && !mouse.dragging ? Theme.pressedColor
             : root.hovered && root.interactive && !mouse.dragging ? Theme.hoverColor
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

        property point pressPos
        property bool dragging: false
        readonly property real dragThreshold: 6

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive || root.hoverable
        preventStealing: root.draggable
        acceptedButtons: root.interactive ? (Qt.LeftButton | Qt.RightButton | Qt.MiddleButton) : Qt.NoButton
        cursorShape: dragging ? Qt.ClosedHandCursor
                   : root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor

        onPressed: m => {
            pressPos = Qt.point(m.x, m.y);
            dragging = false;
        }
        onPositionChanged: m => {
            if (!root.draggable || !(m.buttons & Qt.LeftButton)) return;
            const p = mapToItem(null, m.x, m.y);
            if (!dragging && Math.hypot(m.x - pressPos.x, m.y - pressPos.y) > dragThreshold) {
                dragging = true;
                root.dragStarted(p);
            }
            if (dragging) root.dragMoved(p);
        }
        onReleased: {
            if (dragging) root.dragFinished();
        }
        onCanceled: {
            if (dragging) {
                dragging = false;
                root.dragFinished();
            }
        }
        onClicked: m => {
            if (!dragging) root.clicked(m);
            dragging = false;
        }
        onWheel: w => root.wheel(w)
    }
}

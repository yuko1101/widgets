import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

// Shelf panel: what is held on the shelf (see services/Shelf.qml)
//
// - Drag an item out to drop it into another app (it stays on the shelf)
// - Click: open files and links, copy text. Hover buttons: copy, remove
// - Things can also be dropped on the panel itself
MenuPanel {
    id: root

    panelNamespace: "widgets-shelf"
    readonly property int maxListHeight: 420

    // While an item is dragged out, only the card takes input, so the drop reaches the app below
    property bool draggingOut: false
    passThrough: draggingOut

    // ---- Header ----
    RowLayout {
        Layout.fillWidth: true

        Label {
            Layout.fillWidth: true
            text: "Shelf"
            font.pixelSize: Theme.fontSize + 2
            font.weight: Font.DemiBold
        }
        ActionButton {
            visible: Shelf.items.length > 0
            text: "Clear"
            onClicked: Shelf.clear()
        }
    }

    // ---- Items ----
    Flickable {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, root.maxListHeight, root.height - 140)
        visible: Shelf.items.length > 0
        contentHeight: rows.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: !root.draggingOut

        Column {
            id: rows
            width: list.width
            spacing: 2

            Repeater {
                model: ScriptModel { values: Shelf.items; objectProp: "id" }
                delegate: ShelfRow {
                    width: rows.width
                    onDragStarted: root.draggingOut = true
                    onDragEnded: root.draggingOut = false
                }
            }
        }
    }

    // ---- Empty / drop target ----
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Shelf.items.length > 0 ? 44 : 110
        radius: 10
        color: panelDrop.containsDrag ? Theme.accentSoft : "transparent"
        border.width: 1
        border.color: panelDrop.containsDrag ? Theme.accent : Theme.border

        Column {
            anchors.centerIn: parent
            spacing: 6

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Shelf.items.length === 0
                parts: Icons.shelf()
                size: 22
                color: Theme.textFaint
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Shelf.items.length > 0 ? "Drop here to add" : "Drop files, links or text here"
                font.pixelSize: Theme.fontSizeSmall + 1
                color: Theme.textDim
            }
        }

        DropArea {
            id: panelDrop
            anchors.fill: parent
            onEntered: d => d.accept(Qt.CopyAction)
            onDropped: d => {
                if (d.source) return;
                if (Shelf.addDrop(d) > 0) d.accept(Qt.CopyAction);
            }
        }
    }
}

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.shelf

// Shelf: drop files, links or text on it to hold them for a while (see services/Shelf.qml)
// Click: open the shelf panel, where items can be dragged out again
// (Not named Shelf.qml: that would hide the Shelf singleton)
Chip {
    id: root

    required property var window

    padding: 2
    opensMenu: true
    highlighted: drop.containsDrag
    onClicked: panel.toggle()

    Item {
        implicitWidth: Theme.iconSize
        implicitHeight: Theme.iconSize

        Icon {
            anchors.centerIn: parent
            parts: Icons.shelf()
            color: drop.containsDrag ? Theme.accent : Shelf.items.length > 0 ? Theme.text : Theme.textDim
        }

        // Number of items held
        Rectangle {
            visible: Shelf.items.length > 0
            x: parent.width - width / 2 - 1
            y: -3
            width: Math.max(height, countText.implicitWidth + 6)
            height: 11
            radius: height / 2
            color: Theme.accent

            Text {
                id: countText
                anchors.centerIn: parent
                text: Shelf.items.length > 9 ? "9+" : Shelf.items.length
                font.family: Theme.monoFamily
                font.pixelSize: 8
                font.weight: Font.Bold
                color: Theme.accentFg
            }
        }
    }

    // The whole bar height accepts drops, not just the icon
    DropArea {
        id: drop
        parent: root   // not into the chip's layout
        anchors.fill: parent
        anchors.topMargin: -Theme.outerGap
        anchors.bottomMargin: -Theme.outerGap
        onEntered: d => d.accept(Qt.CopyAction)
        onDropped: d => {
            if (d.source) return;   // dragged out of the shelf itself
            if (Shelf.addDrop(d) > 0) d.accept(Qt.CopyAction);
        }
    }

    ShelfPanel {
        id: panel
        anchorItem: root
        ownerWindow: root.window
    }
}

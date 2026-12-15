import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// One item on the shelf: drag it out, click to open (files, links) or copy (text)
Rectangle {
    id: root

    required property var modelData
    readonly property var item: modelData

    signal dragStarted()
    signal dragEnded()

    property bool copied: false
    property url dragImage: ""

    readonly property bool isImage: item.kind === "image"
        || item.kind === "file" && /\.(png|jpe?g|gif|webp|svg|bmp|avif)$/i.test(item.name)

    implicitHeight: 46
    radius: 10
    color: drag.active ? Theme.accentSoft : hover.hovered ? Theme.hoverColor : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    HoverHandler {
        id: hover
        // The drag image has to exist before the drag starts
        onHoveredChanged: if (hovered && root.dragImage == "") thumb.grabToImage(r => root.dragImage = r.url)
    }

    TapHandler {
        onTapped: {
            if (root.item.kind === "text") root.copyItem();
            else Shelf.open(root.item);
        }
    }

    // Dragging out: a real drag-and-drop to other apps (Drag.Automatic)
    DragHandler {
        id: drag
        target: null
        onActiveChanged: if (active) root.dragStarted()
    }
    Drag.active: drag.active
    Drag.dragType: Drag.Automatic
    Drag.supportedActions: Qt.CopyAction
    Drag.mimeData: Shelf.mimeData(item)
    Drag.imageSource: dragImage
    Drag.hotSpot.x: 16
    Drag.hotSpot.y: 16
    Drag.onDragFinished: root.dragEnded()

    function copyItem() {
        Shelf.copy(item);
        copied = true;
        copiedTimer.restart();
    }
    Timer { id: copiedTimer; interval: 1400; onTriggered: root.copied = false }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 7
        anchors.rightMargin: 8
        spacing: 9

        // Thumbnail for images, an icon for everything else
        Rectangle {
            id: thumb
            implicitWidth: 32
            implicitHeight: 32
            radius: 7
            color: Theme.hoverColor
            clip: true

            Image {
                id: image
                anchors.fill: parent
                visible: root.isImage && status === Image.Ready
                source: root.isImage ? root.item.uri : ""
                sourceSize: Qt.size(64, 64)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Icon {
                anchors.centerIn: parent
                visible: !image.visible
                parts: root.item.kind === "text" ? Icons.text()
                     : root.item.kind === "link" ? Icons.link()
                     : Icons.file()
                size: 16
                color: Theme.textDim
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Label {
                Layout.fillWidth: true
                text: root.item.name
                textFormat: Text.PlainText
            }
            Label {
                Layout.fillWidth: true
                text: root.copied ? "Copied" : root.item.detail
                textFormat: Text.PlainText
                elide: Text.ElideMiddle
                font.pixelSize: Theme.fontSizeSmall
                color: root.copied ? Theme.accent : Theme.textDim
            }
        }

        RowLayout {
            spacing: 0
            opacity: hover.hovered && !drag.active ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

            RowButton { parts: Icons.copy(); onClicked: root.copyItem() }
            RowButton { parts: Icons.close(); onClicked: Shelf.remove(root.item.id) }
        }
    }

    component RowButton: Item {
        id: button
        property var parts
        signal clicked()

        implicitWidth: 24
        implicitHeight: 24

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: buttonMouse.containsMouse ? Theme.pressedColor : "transparent"
        }
        Icon {
            anchors.centerIn: parent
            parts: button.parts
            size: 13
            color: Theme.textDim
        }
        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }
}

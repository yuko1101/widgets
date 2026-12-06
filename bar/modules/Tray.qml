import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.config
import qs.components
import qs.services

// StatusNotifierItem tray
//
//   [‹] [unpinned icons…] | [pinned icons…]
//
// - Pinned icons are always shown; the rest collapse behind the "‹" button
// - Drag & drop to reorder. Dropping across the divider pins / unpins
//   (the hidden side opens automatically while dragging)
// - Pinning can also be toggled from the bottom of the right-click menu
// - Pin state and order are saved in TrayPins
Item {
    id: root

    required property var window

    property bool expanded: false

    readonly property var items: SystemTray.items.values
    readonly property var pinnedItems: TrayPins.sortPinned(items)
    readonly property var hiddenItems: TrayPins.sortHidden(items)
    readonly property int hiddenCount: hiddenItems.length

    // Whether to show the hidden side (always open while dragging)
    readonly property bool drawerOpen: expanded || dragging

    visible: items.length > 0
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    // Collapse once there are no hidden icons left
    onHiddenCountChanged: if (hiddenCount === 0) expanded = false

    // ---- Drag & drop ----
    property var dragItem: null          // SystemTrayItem being dragged
    property real dragX: 0               // Pointer x (in this Item's coordinates)
    property bool dropPinned: false      // Whether the drop target is the pinned side
    property int dropIndex: 0            // Drop position (index among the items excluding the one being dragged)
    property real indicatorX: 0
    readonly property bool dragging: dragItem !== null

    function beginDrag(item, windowPos) {
        dragItem = item;
        updateDrag(windowPos);
    }

    function updateDrag(windowPos) {
        dragX = mapFromItem(null, windowPos.x, windowPos.y).x;
        const divX = divider.mapToItem(root, divider.width / 2, 0).x;
        dropPinned = dragX >= divX;

        // Left/right edges of the buttons on the drop side (excluding the one being dragged)
        const rep = dropPinned ? pinnedRepeater : hiddenRepeater;
        const rects = [];
        for (let i = 0; i < rep.count; i++) {
            const b = rep.itemAt(i);
            if (!b || b.modelData === dragItem) continue;
            const p = b.mapToItem(root, 0, 0);
            rects.push({ left: p.x, right: p.x + b.width });
        }

        let index = 0;
        while (index < rects.length && (rects[index].left + rects[index].right) / 2 < dragX) index++;
        dropIndex = index;

        if (rects.length === 0) indicatorX = dropPinned ? divX + 4 : divX - 4;
        else if (index < rects.length) indicatorX = rects[index].left;
        else indicatorX = rects[rects.length - 1].right;
    }

    function endDrag() {
        if (!dragItem) return;
        const id = TrayPins.keyOf(dragItem);
        const pinnedIds = pinnedItems.map(i => TrayPins.keyOf(i)).filter(k => k !== id);
        const hiddenIds = hiddenItems.map(i => TrayPins.keyOf(i)).filter(k => k !== id);
        (dropPinned ? pinnedIds : hiddenIds).splice(dropIndex, 0, id);
        dragItem = null;
        TrayPins.setOrder(pinnedIds, hiddenIds);
    }

    // ---- A single tray icon ----
    component TrayButton: Chip {
        id: button
        required property SystemTrayItem modelData
        padding: 5
        opensMenu: true
        draggable: true

        // Leave the original position faintly visible while dragging
        opacity: root.dragItem === modelData ? 0.25 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

        onClicked: m => {
            if (m.button === Qt.LeftButton && !modelData.onlyMenu) modelData.activate();
            else if (m.button === Qt.MiddleButton) modelData.secondaryActivate();
            else menu.toggle();   // Right-click (show the pin entry even if the app has no menu)
        }
        onWheel: w => modelData.scroll(w.angleDelta.y, false)
        onDragStarted: p => root.beginDrag(modelData, p)
        onDragMoved: p => root.updateDrag(p)
        onDragFinished: root.endDrag()

        TrayIcon { item: button.modelData }

        // Custom-styled context menu
        TrayMenu {
            id: menu
            trayItem: button.modelData
            menuHandle: button.modelData.hasMenu ? button.modelData.menu : null
            anchorItem: button
            ownerWindow: root.window
        }
    }

    component TrayIcon: IconImage {
        property SystemTrayItem item
        implicitSize: 16
        source: {
            let icon = item?.icon ?? "";
            // Resolve icons in "name?path=/dir" form
            if (icon.includes("?path=")) {
                const [name, path] = icon.split("?path=");
                icon = `file://${path}/${name.slice(name.lastIndexOf("/") + 1)}`;
            }
            return icon;
        }
    }

    RowLayout {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        // ---- Button that reveals the hidden icons ----
        Chip {
            visible: root.hiddenCount > 0 || root.dragging
            padding: 3
            onClicked: root.expanded = !root.expanded

            Icon {
                parts: Icons.chevronLeft()
                size: 13
                color: Theme.textDim
                // Flip the arrow while open to indicate "close"
                rotation: root.drawerOpen ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic } }
            }
        }

        // ---- Unpinned icons ----
        Item {
            id: drawer
            clip: true
            implicitHeight: Theme.chipHeight
            // While dragging, keep a little width as a drop target even when the hidden side is empty
            readonly property real openWidth: Math.max(Math.ceil(hiddenRow.implicitWidth), root.dragging ? 20 : 0)
            Layout.preferredWidth: root.drawerOpen ? openWidth : 0
            opacity: root.drawerOpen ? 1 : 0
            Behavior on Layout.preferredWidth { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.animMed } }

            RowLayout {
                id: hiddenRow
                // Align the right edges so it appears to open toward the left
                x: drawer.width - width
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Repeater {
                    id: hiddenRepeater
                    model: root.hiddenItems
                    delegate: TrayButton {}
                }
            }
        }

        // ---- Divider (between the hidden side and the pinned side) ----
        Rectangle {
            id: divider
            implicitWidth: 1
            implicitHeight: 14
            color: root.dragging ? Theme.textDim : Theme.border
            Layout.leftMargin: 3
            Layout.rightMargin: 3
            visible: root.drawerOpen
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
        }

        // ---- Pinned icons ----
        Item {
            implicitWidth: Math.max(Math.ceil(pinnedRow.implicitWidth), root.dragging && root.pinnedItems.length === 0 ? 20 : 0)
            implicitHeight: Theme.chipHeight

            RowLayout {
                id: pinnedRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Repeater {
                    id: pinnedRepeater
                    model: root.pinnedItems
                    delegate: TrayButton {}
                }
            }
        }

        // ---- Separator between the tray and other modules ----
        Rectangle {
            implicitWidth: 1
            implicitHeight: 16
            color: Theme.border
            Layout.leftMargin: 4
            Layout.rightMargin: 2
        }
    }

    // ---- Drag feedback ----
    // Line marking the drop position
    Rectangle {
        visible: root.dragging
        x: Math.round(root.indicatorX - width / 2)
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: 18
        radius: 1
        color: Theme.accent
        z: 10
    }
    // Icon that follows the pointer
    TrayIcon {
        visible: root.dragging
        item: root.dragItem
        x: Math.round(root.dragX - width / 2)
        anchors.verticalCenter: parent.verticalCenter
        opacity: 0.85
        z: 11
    }
}

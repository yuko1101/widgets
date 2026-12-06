import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// Tray icon context menu (DBusMenu rendered with a custom design)
//
// - Instead of an xdg_popup grab, the menu is drawn on a transparent overlay layer below the bar.
//     * During a grab the mouse press is taken by the popup, so another icon
//       could not reopen its menu in one click. With an overlay, clicks on the bar get through
//     * The overlay avoids the bar's exclusive zone, so it never covers the bar
//     * Clicking anywhere outside the menu hits the overlay and closes it
// - While open, the overlay holds the keyboard:
//     ↑↓ move / Enter/Space activate / → into submenu / ← back / Esc close
// - Submenus slide in place inside the same panel instead of opening nested popups
// - Supports checkboxes / radio buttons / separators / icons / disabled items
// - Only one can be open at a time (Popups)
PanelWindow {
    id: root

    required property var menuHandle     // SystemTrayItem.menu
    required property Item anchorItem
    required property var ownerWindow    // PanelWindow of the bar that shows the menu
    property var trayItem: null          // SystemTrayItem (used to toggle pinning)

    // Show a "Pin" row at the end of the top-level menu. For keyboard selection it is treated as the index right after the entries (pinIndex)
    readonly property bool showPinRow: trayItem !== null && stack.length <= 1
    readonly property int pinIndex: currentEntries.length
    readonly property bool pinned: trayItem ? TrayPins.pinned.includes(TrayPins.keyOf(trayItem)) : false
    function togglePin() {
        TrayPins.toggle(trayItem);
        close();
    }

    readonly property int gap: 6         // Distance from the bar's bottom edge to the panel
    readonly property int screenMargin: 8
    readonly property int minWidth: 200
    readonly property int maxWidth: 360

    // Submenu navigation: [{ handle, title }]
    property var stack: []
    readonly property var current: stack.length > 0 ? stack[stack.length - 1] : null
    property int direction: 1   // 1: forward / -1: back (slide direction)

    // Item selected by keyboard / hover (-1: none)
    property int currentIndex: -1

    // If any item in the current menu has an icon / check,
    // reserve that column on every row so the left edges line up
    readonly property var currentEntries: opener.children?.values ?? []
    readonly property bool reserveIcon: currentEntries.some(e => !e.isSeparator && resolveIcon(e.icon) !== "")
    readonly property bool reserveIndicator: currentEntries.some(e => !e.isSeparator && e.buttonType !== QsMenuButtonType.None)

    // Return "" for icons missing from the theme (avoid broken images)
    function resolveIcon(src: string): string {
        if (!src) return "";
        const prefix = "image://icon/";
        if (src.startsWith(prefix)) {
            const name = src.slice(prefix.length).split("?")[0];
            return Quickshell.iconPath(name, true);
        }
        return src;
    }

    // ---- Open / close ----
    function open() {
        updateAnchor();
        stack = [{ handle: menuHandle, title: "" }];
        currentIndex = -1;
        visible = true;
        Popups.opened(root);
    }
    function close() { visible = false; }
    function toggle() { visible ? close() : open(); }

    onVisibleChanged: {
        if (visible) {
            keys.forceActiveFocus();
        } else {
            stack = [];
            Popups.closed(root);
        }
    }

    // ---- Submenus ----
    function push(entry) {
        direction = 1;
        stack = stack.concat([{ handle: entry, title: entry.text }]);
        currentIndex = -1;
    }
    function pop() {
        if (stack.length <= 1) return;
        direction = -1;
        stack = stack.slice(0, -1);
        currentIndex = -1;
    }

    function activate(entry) {
        if (!entry || entry.isSeparator || !entry.enabled) return;
        if (entry.hasChildren) {
            push(entry);
        } else {
            entry.triggered();
            close();
        }
    }

    // ---- Keyboard ----
    function selectable(i: int): bool {
        if (showPinRow && i === pinIndex) return true;
        const e = currentEntries[i];
        return !!e && !e.isSeparator && e.enabled;
    }
    function moveSelection(step: int) {
        const n = currentEntries.length + (showPinRow ? 1 : 0);
        if (n === 0) return;
        let i = currentIndex;
        for (let k = 0; k < n; k++) {
            i = i < 0 ? (step > 0 ? 0 : n - 1) : (i + step + n) % n;
            if (selectable(i)) { currentIndex = i; return; }
        }
    }

    // ---- Position ----
    // Horizontal center of the icon (screen coordinates). The bar spans the screen width with outerGap side margins
    property real anchorCenterX: 0
    function updateAnchor() {
        const p = anchorItem.mapToItem(ownerWindow.contentItem, 0, 0);
        anchorCenterX = Theme.outerGap + p.x + anchorItem.width / 2;
    }

    // ---- Overlay layer ----
    // Anchor to all edges while respecting exclusive zones → covers the whole area below the bar (and other panels)
    screen: ownerWindow.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    color: "transparent"
    visible: false

    WlrLayershell.namespace: "widgets-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    BackgroundEffect.blurRegion: Region { item: panel; radius: panel.radius }

    QsMenuOpener {
        id: opener
        menu: root.current?.handle ?? null
    }

    // Close on clicks outside the menu
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.close()
    }

    // Receives key input
    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            switch (e.key) {
            case Qt.Key_Down:
            case Qt.Key_Tab:
                root.moveSelection(1); break;
            case Qt.Key_Up:
            case Qt.Key_Backtab:
                root.moveSelection(-1); break;
            case Qt.Key_Home:
                root.currentIndex = -1; root.moveSelection(1); break;
            case Qt.Key_End:
                root.currentIndex = -1; root.moveSelection(-1); break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                if (root.showPinRow && root.currentIndex === root.pinIndex) root.togglePin();
                else root.activate(root.currentEntries[root.currentIndex]);
                break;
            case Qt.Key_Right: {
                const cur = root.currentEntries[root.currentIndex];
                if (cur?.hasChildren) root.activate(cur);
                break;
            }
            case Qt.Key_Left:
            case Qt.Key_Backspace:
                root.pop(); break;
            case Qt.Key_Escape:
                root.close(); break;
            default:
                return;
            }
            e.accepted = true;
        }
    }

    // ---- Shadow ----
    RectangularShadow {
        anchors.fill: panel
        radius: panel.radius
        blur: 16
        spread: 0
        offset.y: 4
        color: Qt.rgba(0, 0, 0, 0.45)
        opacity: panel.opacity
        scale: panel.scale
    }

    // ---- Panel ----
    Rectangle {
        id: panel

        // Center horizontally right below the icon, without going past the screen edges
        x: Math.round(Math.max(root.screenMargin,
                               Math.min(root.width - width - root.screenMargin,
                                        root.anchorCenterX - width / 2)))
        y: root.gap
        width: Math.max(root.minWidth, Math.min(root.maxWidth, Math.ceil(content.implicitWidth) + 12))
        height: Math.ceil(content.implicitHeight) + 12
        radius: 12
        color: Theme.surfaceStrong
        border.color: Theme.border
        border.width: 1

        // Drops in slightly from above when opening
        transformOrigin: Item.Top
        opacity: root.visible ? 1 : 0
        scale: root.visible ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        Behavior on scale { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic } }

        // Glassy highlight
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: parent.radius - 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.sheen }
                GradientStop { position: 0.4; color: "transparent" }
            }
        }

        ColumnLayout {
            id: content
            x: 6
            y: 6
            width: panel.width - 12
            spacing: 1

            // Submenu header (back)
            MenuRow {
                visible: root.stack.length > 1
                Layout.fillWidth: true
                leading: Icon { parts: Icons.chevronLeft(); size: 14; color: Theme.textDim }
                reserveSlots: false
                label: root.current?.title ?? ""
                bold: true
                onActivated: root.pop()
            }
            Rectangle {
                visible: root.stack.length > 1
                Layout.fillWidth: true
                Layout.topMargin: 3
                Layout.bottomMargin: 3
                implicitHeight: 1
                color: Theme.border
            }

            // Entry list that slides when switching menus
            ColumnLayout {
                id: entries
                Layout.fillWidth: true
                spacing: 1

                // Slide-in when switching menus
                property real slide: 0
                transform: Translate { x: entries.slide }
                Connections {
                    target: root
                    function onStackChanged() {
                        if (root.stack.length === 0) return;
                        slideAnim.from = 24 * root.direction;
                        slideAnim.restart();
                        fadeAnim.restart();
                    }
                }
                NumberAnimation { id: slideAnim; target: entries; property: "slide"; to: 0; duration: Theme.animMed; easing.type: Easing.OutCubic }
                NumberAnimation { id: fadeAnim; target: entries; property: "opacity"; from: 0; to: 1; duration: Theme.animMed }

                Repeater {
                    model: opener.children

                    delegate: Loader {
                        id: entryLoader
                        required property QsMenuEntry modelData
                        required property int index
                        Layout.fillWidth: true
                        sourceComponent: modelData.isSeparator ? separatorComponent : itemComponent

                        Component {
                            id: separatorComponent
                            Item {
                                implicitHeight: 9
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    height: 1
                                    color: Theme.border
                                }
                            }
                        }

                        Component {
                            id: itemComponent
                            MenuRow {
                                readonly property QsMenuEntry entry: entryLoader.modelData
                                enabled: entry.enabled
                                label: entry.text
                                iconSource: root.resolveIcon(entry.icon)
                                buttonType: entry.buttonType
                                checkState: entry.checkState
                                hasChildren: entry.hasChildren
                                highlighted: root.currentIndex === entryLoader.index
                                onHoveredChanged: if (hovered) root.currentIndex = entryLoader.index
                                onActivated: root.activate(entry)
                            }
                        }
                    }
                }
            }

            // ---- Pin toggle (top-level menu only) ----
            Rectangle {
                visible: root.showPinRow && root.currentEntries.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                implicitHeight: 1
                color: Theme.border
            }
            MenuRow {
                visible: root.showPinRow
                Layout.fillWidth: true
                reserveSlots: false
                leading: Icon {
                    parts: Icons.pin()
                    size: 14
                    color: root.pinned ? Theme.accent : Theme.textDim
                }
                label: root.pinned ? "Unpin" : "Pin"
                highlighted: root.currentIndex === root.pinIndex
                onHoveredChanged: if (hovered) root.currentIndex = root.pinIndex
                onActivated: root.togglePin()
            }
        }
    }

    // ---- A single menu row ----
    component MenuRow: Item {
        id: row

        property string label: ""
        property string iconSource: ""
        property int buttonType: QsMenuButtonType.None
        property int checkState: Qt.Unchecked
        property bool hasChildren: false
        property bool bold: false
        property Component leading: null
        property bool reserveSlots: true   // Whether to reserve the check / icon columns
        property bool highlighted: false   // Selected via keyboard
        readonly property bool hovered: mouse.containsMouse

        signal activated()

        readonly property bool checked: checkState === Qt.Checked

        implicitHeight: 30
        implicitWidth: rowLayout.implicitWidth + 20

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: mouse.pressed ? Theme.pressedColor
                 : (row.highlighted || mouse.containsMouse) && row.enabled ? Theme.hoverColor
                 : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
        }

        RowLayout {
            id: rowLayout
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            opacity: row.enabled ? 1 : 0.4

            // Back arrow, etc.
            Loader {
                active: row.leading !== null
                visible: active
                sourceComponent: row.leading
            }

            // Checkbox / radio column (reserved on every row if any item in the menu has one)
            Item {
                visible: row.reserveSlots && root.reserveIndicator
                implicitWidth: 16
                implicitHeight: 16

                // Checkbox
                Rectangle {
                    anchors.fill: parent
                    visible: row.buttonType === QsMenuButtonType.CheckBox
                    radius: 5
                    color: row.checked ? Theme.accent : "transparent"
                    border.width: row.checked ? 0 : 1.5
                    border.color: Theme.textDim
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    Icon {
                        anchors.centerIn: parent
                        visible: row.checked
                        parts: Icons.check()
                        size: 13
                        strokeWidth: 3
                        color: Theme.accentFg
                    }
                }

                // Radio button
                Rectangle {
                    anchors.fill: parent
                    visible: row.buttonType === QsMenuButtonType.RadioButton
                    radius: 8
                    color: "transparent"
                    border.width: 1.5
                    border.color: row.checked ? Theme.accent : Theme.textDim
                    Rectangle {
                        anchors.centerIn: parent
                        width: 8
                        height: 8
                        radius: 4
                        color: Theme.accent
                        scale: row.checked ? 1 : 0
                        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutBack } }
                    }
                }
            }

            // Icon column (same as above)
            Item {
                visible: row.reserveSlots && root.reserveIcon
                implicitWidth: 16
                implicitHeight: 16
                IconImage {
                    anchors.fill: parent
                    visible: row.iconSource !== ""
                    source: row.iconSource
                }
            }

            Label {
                Layout.fillWidth: true
                text: row.label.replace(/_(?!_)/g, "")   // Strip DBusMenu mnemonic markers "_"
                font.weight: row.bold ? Font.DemiBold : Font.Medium
                color: Theme.text
            }

            Icon {
                visible: row.hasChildren
                parts: Icons.chevronRight()
                size: 14
                color: Theme.textDim
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: row.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: row.activated()
        }
    }
}

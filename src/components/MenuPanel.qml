import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.config

// Base of the panels opened from a bar chip (network, Bluetooth): a card below the chip, with
// its children laid out in a column
//
//   MenuPanel { anchorItem: chip; ownerWindow: bar; panelNamespace: "widgets-foo"; Label { … } }
//
// Drawn on a transparent overlay below the bar like the tray menu (see TrayMenu.qml for why no
// xdg_popup grab is used): clicking outside or pressing Esc closes it, and only one menu is
// open at a time (Popups).
PanelWindow {
    id: root

    required property Item anchorItem
    required property var ownerWindow    // PanelWindow of the bar that shows the panel
    required property string panelNamespace
    default property alias content: column.data

    property int panelWidth: 320
    // Only the card takes input (e.g. while dragging something out of it to another app)
    property bool passThrough: false
    readonly property int gap: 6
    readonly property int screenMargin: 8

    // ---- Open / close ----
    function open() {
        updateAnchor();
        visible = true;
        Popups.opened(root);
    }
    function close() { visible = false; }
    function toggle() { visible ? close() : open(); }

    // Give the keyboard focus back to the panel (after a text field had it), so Esc closes it
    function takeFocus() { keys.forceActiveFocus(); }

    onVisibleChanged: {
        if (visible) takeFocus();
        else Popups.closed(root);
    }

    // ---- Position ----
    // Horizontal center of the chip (screen coordinates)
    property real anchorCenterX: 0
    function updateAnchor() {
        const p = anchorItem.mapToItem(ownerWindow.contentItem, 0, 0);
        anchorCenterX = Theme.outerGap + p.x + anchorItem.width / 2;
    }

    // ---- Overlay layer (covers the area below the bar) ----
    screen: ownerWindow.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    color: "transparent"
    visible: false

    WlrLayershell.namespace: panelNamespace
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    BackgroundEffect.blurRegion: Region { item: panel; radius: panel.radius }
    mask: passThrough ? cardRegion : null
    Region { id: cardRegion; item: panel }

    // Close on clicks outside the panel
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.close()
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.close()
    }

    RectangularShadow {
        anchors.fill: panel
        radius: panel.radius
        blur: 16
        offset.y: 4
        color: Qt.rgba(0, 0, 0, 0.45)
        opacity: panel.opacity
        scale: panel.scale
    }

    Rectangle {
        id: panel

        // Centered under the chip, kept inside the screen
        x: Math.round(Math.max(root.screenMargin,
                               Math.min(root.width - width - root.screenMargin,
                                        root.anchorCenterX - width / 2)))
        y: root.gap
        width: root.panelWidth
        height: column.implicitHeight + 24
        radius: 14
        color: Theme.surfaceStrong
        border.color: Theme.border
        border.width: 1
        clip: true

        // Drops in slightly from above when opening
        transformOrigin: Item.Top
        opacity: root.visible ? 1 : 0
        scale: root.visible ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        Behavior on scale { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic } }

        // Swallow clicks on the panel itself so they don't reach the outside-click catcher
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: column
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 10
        }
    }
}

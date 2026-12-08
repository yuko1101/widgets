import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

// Notification center: history, Do Not Disturb toggle and "Clear all"
//
// Drawn on a transparent overlay below the bar like the tray menu (see TrayMenu.qml for why
// no xdg_popup grab is used): clicking outside or pressing Esc closes it, and only one menu
// can be open at a time (Popups).
PanelWindow {
    id: root

    required property Item anchorItem
    required property var ownerWindow    // PanelWindow of the bar that shows the center

    readonly property int panelWidth: 380
    readonly property int gap: 6
    readonly property int screenMargin: 8

    // ---- Open / close ----
    function open() {
        updateAnchor();
        visible = true;
        Popups.opened(root);
        Notifs.markRead();
    }
    function close() { visible = false; }
    function toggle() { visible ? close() : open(); }

    onVisibleChanged: {
        if (visible) keys.forceActiveFocus();
        else Popups.closed(root);
    }

    // ---- Position ----
    // Horizontal center of the bell (screen coordinates)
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

    WlrLayershell.namespace: "widgets-notification-center"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    BackgroundEffect.blurRegion: Region { item: panel; radius: panel.radius }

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

    // ---- Shadow ----
    RectangularShadow {
        anchors.fill: panel
        radius: panel.radius
        blur: 16
        offset.y: 4
        color: Qt.rgba(0, 0, 0, 0.45)
        opacity: panel.opacity
        scale: panel.scale
    }

    // ---- Panel ----
    Rectangle {
        id: panel

        // Centered under the bell, kept inside the screen
        x: Math.round(Math.max(root.screenMargin,
                               Math.min(root.width - width - root.screenMargin,
                                        root.anchorCenterX - width / 2)))
        y: root.gap
        width: root.panelWidth
        height: Math.min(column.implicitHeight + 24, root.height - root.gap - root.screenMargin)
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

            // ---- Header ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Label {
                    text: "Notifications"
                    font.pixelSize: Theme.fontSize + 2
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }

                // Do Not Disturb
                HeaderButton {
                    active: Notifs.dnd
                    Icon {
                        parts: Notifs.dnd ? Icons.bellOff() : Icons.bell()
                        size: 13
                        color: Notifs.dnd ? Theme.accentFg : Theme.textDim
                    }
                    Label {
                        text: "Do not disturb"
                        font.pixelSize: Theme.fontSizeSmall + 1
                        color: Notifs.dnd ? Theme.accentFg : Theme.text
                    }
                    onClicked: Notifs.setDnd(!Notifs.dnd)
                }

                HeaderButton {
                    visible: Notifs.history.length > 0
                    Label {
                        text: "Clear all"
                        font.pixelSize: Theme.fontSizeSmall + 1
                    }
                    onClicked: Notifs.clearAll()
                }
            }

            // ---- History ----
            ListView {
                id: list
                Layout.fillWidth: true
                // Grow with the content up to the available height, then scroll
                Layout.preferredHeight: Math.min(contentHeight,
                    root.height - root.gap - root.screenMargin - 24 - 10 - 28)
                visible: count > 0
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds

                model: ScriptModel { values: Notifs.history }
                delegate: NotificationCard {
                    required property var modelData
                    notification: modelData
                    width: ListView.view.width
                }

                remove: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "x"; to: list.width; duration: Theme.animMed; easing.type: Easing.InCubic }
                        NumberAnimation { property: "opacity"; to: 0; duration: Theme.animMed }
                    }
                }
                displaced: Transition {
                    NumberAnimation { property: "y"; duration: Theme.animMed; easing.type: Easing.OutCubic }
                }
            }

            // ---- Empty state ----
            ColumnLayout {
                visible: list.count === 0
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.bottomMargin: 16
                spacing: 8

                Icon {
                    Layout.alignment: Qt.AlignHCenter
                    parts: Icons.bell()
                    size: 28
                    color: Theme.textFaint
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No notifications"
                    color: Theme.textDim
                }
            }
        }
    }

    // Small pill button in the header
    component HeaderButton: Rectangle {
        id: button
        property bool active: false
        default property alias content: row.data
        signal clicked()

        implicitWidth: row.implicitWidth + 16
        implicitHeight: 24
        radius: 12
        color: active ? Theme.accent
             : mouse.pressed ? Theme.pressedColor
             : mouse.containsMouse ? Theme.hoverColor
             : Theme.hoverColor
        Behavior on color { ColorAnimation { duration: Theme.animFast } }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 5
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }
}

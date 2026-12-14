import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import qs.config
import qs.components

// Network panel: Wi-Fi switch, list of networks in range (see WifiRow), wired connection
//
// Drawn on a transparent overlay below the bar like the other menus (see TrayMenu.qml):
// clicking outside or pressing Esc closes it, and only one menu is open at a time (Popups).
// Scanning for networks only runs while the panel is open.
PanelWindow {
    id: root

    required property Item anchorItem
    required property var ownerWindow    // PanelWindow of the bar that shows the panel

    readonly property int panelWidth: 320
    readonly property int maxListHeight: 400
    readonly property int gap: 6
    readonly property int screenMargin: 8

    // ---- Devices ----
    readonly property var devices: Networking.devices.values
    readonly property var wifiDevice: devices.find(d => d.type === DeviceType.Wifi && d.connected)
                                   ?? devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDevice: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property bool wifiOn: Networking.wifiEnabled && Networking.wifiHardwareEnabled

    // Connected first, then saved, then by signal. The signal is compared in the steps the icon
    // shows, so small changes do not keep reordering the list
    readonly property var networks: {
        if (!wifiDevice || !wifiOn) return [];
        const rank = n => n.connected ? 0 : n.stateChanging ? 1 : n.known ? 2 : 3;
        const bars = n => n.signalStrength >= 0.67 ? 3 : n.signalStrength >= 0.34 ? 2 : 1;
        return Array.from(wifiDevice.networks.values)
            // Saved networks out of range are listed with no signal
            .filter(n => n.name && (n.signalStrength > 0 || n.connected || n.stateChanging))
            .sort((a, b) => rank(a) - rank(b) || bars(b) - bars(a) || a.name.localeCompare(b.name));
    }
    property var expandedNetwork: null

    // Scan while open. RestoreNone: the panel sets the property for as long as it exists
    Binding {
        target: root.wifiDevice
        when: root.wifiDevice !== null
        property: "scannerEnabled"
        value: root.visible && root.wifiOn
        restoreMode: Binding.RestoreNone
    }

    // ---- Open / close ----
    function open() {
        updateAnchor();
        visible = true;
        Popups.opened(root);
    }
    function close() { visible = false; }
    function toggle() { visible ? close() : open(); }

    onVisibleChanged: {
        if (visible) {
            keys.forceActiveFocus();
        } else {
            expandedNetwork = null;
            Popups.closed(root);
        }
    }
    // The password field had the focus: take it back so Esc still closes the panel
    onExpandedNetworkChanged: if (!expandedNetwork) keys.forceActiveFocus()

    // ---- Position ----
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

    WlrLayershell.namespace: "widgets-network"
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

            // ---- Wired ----
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 10
                visible: root.wiredDevice !== null
                spacing: 10

                Icon { parts: Icons.ethernet(); size: 16; color: Theme.accent }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label { text: "Wired" }
                    Label {
                        readonly property int speed: root.wiredDevice?.linkSpeed ?? 0   // Mb/s
                        text: [root.wiredDevice?.name ?? "",
                               speed >= 1000 ? `${speed / 1000} Gb/s` : speed > 0 ? `${speed} Mb/s` : ""]
                              .filter(s => s).join(" · ")
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textDim
                    }
                }
            }

            // ---- Wi-Fi switch ----
            RowLayout {
                Layout.fillWidth: true
                visible: root.wifiDevice !== null

                Label {
                    Layout.fillWidth: true
                    text: "Wi-Fi"
                    font.pixelSize: Theme.fontSize + 2
                    font.weight: Font.DemiBold
                }
                Toggle {
                    enabled: Networking.wifiHardwareEnabled
                    checked: root.wifiOn
                    onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                }
            }

            // ---- Networks ----
            Flickable {
                id: list
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, root.maxListHeight, root.height - 140)
                visible: root.networks.length > 0
                contentHeight: rows.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                // Not a ListView: rows keep their state (password, error) while scrolled out of view
                Column {
                    id: rows
                    width: list.width
                    spacing: 2

                    move: Transition {
                        NumberAnimation { property: "y"; duration: Theme.animMed; easing.type: Easing.OutCubic }
                    }

                    Repeater {
                        model: ScriptModel { values: root.networks }
                        delegate: WifiRow {
                            id: row
                            required property var modelData
                            network: modelData
                            width: rows.width
                            height: implicitHeight
                            panelOpen: root.visible
                            expanded: root.expandedNetwork === modelData
                            onExpandRequested: on => {
                                if (on) root.expandedNetwork = modelData;
                                else if (expanded) root.expandedNetwork = null;
                            }
                        }
                    }
                }
            }

            // ---- Nothing to list ----
            Label {
                Layout.fillWidth: true
                Layout.topMargin: 12
                Layout.bottomMargin: 16
                visible: root.networks.length === 0 && (root.wifiDevice !== null || root.wiredDevice === null)
                horizontalAlignment: Text.AlignHCenter
                text: !root.wifiDevice ? "Not connected"
                    : !Networking.wifiHardwareEnabled ? "Wi-Fi is turned off by a hardware switch"
                    : !Networking.wifiEnabled ? "Wi-Fi is off"
                    : "Looking for networks…"
                color: Theme.textDim
            }
        }
    }
}

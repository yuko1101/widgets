import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.config
import qs.components

// Network panel: Wi-Fi switch, list of networks in range (see WifiRow), wired connection
// Scanning for networks only runs while the panel is open.
MenuPanel {
    id: root

    panelNamespace: "widgets-network"
    readonly property int maxListHeight: 400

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

    onVisibleChanged: if (!visible) expandedNetwork = null
    // The password field had the focus: take it back so Esc still closes the panel
    onExpandedNetworkChanged: if (!expandedNetwork) takeFocus()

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

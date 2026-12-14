import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.config
import qs.components

// Bluetooth panel: switch, paired devices and devices nearby (see DeviceRow)
// Scanning for devices only runs while the panel is open.
MenuPanel {
    id: root

    panelNamespace: "widgets-bluetooth"
    readonly property int maxListHeight: 400

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property bool blocked: adapter?.state === BluetoothAdapterState.Blocked
    readonly property bool switching: adapter?.state === BluetoothAdapterState.Enabling
                                   || adapter?.state === BluetoothAdapterState.Disabling

    // Connected first, then paired, then by name. Devices that did not tell their name are
    // left out: they would only show up as an address
    readonly property var devices: {
        if (!adapter || !on) return [];
        const rank = d => d.connected ? 0 : d.paired ? 1 : 2;
        return Array.from(adapter.devices.values)
            .filter(d => d.paired || d.connected || d.deviceName)
            .sort((a, b) => rank(a) - rank(b) || a.name.localeCompare(b.name));
    }
    property var expandedDevice: null

    // ---- Scanning ----
    // Not a Binding: BlueZ also reports "discovering" for the scans of other programs
    readonly property bool wantScan: visible && on
    onWantScanChanged: if (adapter && (on || !wantScan)) adapter.discovering = wantScan

    // ---- Pairing ----
    // Without a pairing agent BlueZ keeps the adapter from bonding, so the pairing could be lost
    // on the next disconnect. Allow it while pairing, and only then, since it also lets others pair
    readonly property bool pairing: devices.some(d => d.pairing)
    property bool pairableByUs: false
    function pair(device) {
        if (!adapter.pairable) {
            pairableByUs = true;
            adapter.pairable = true;
        }
        device.pair();
    }
    onPairingChanged: {
        if (pairing || !pairableByUs) return;
        pairableByUs = false;
        if (adapter) adapter.pairable = false;
    }

    onVisibleChanged: if (!visible) expandedDevice = null

    // ---- Switch ----
    RowLayout {
        Layout.fillWidth: true

        Label {
            Layout.fillWidth: true
            text: "Bluetooth"
            font.pixelSize: Theme.fontSize + 2
            font.weight: Font.DemiBold
        }
        Toggle {
            enabled: root.adapter !== null && !root.blocked && !root.switching
            checked: root.on
            onToggled: root.adapter.enabled = !root.adapter.enabled
        }
    }

    // ---- Devices ----
    Flickable {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, root.maxListHeight, root.height - 140)
        visible: root.devices.length > 0
        contentHeight: rows.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // Not a ListView: rows keep their state (error, pairing) while scrolled out of view
        Column {
            id: rows
            width: list.width
            spacing: 2

            move: Transition {
                NumberAnimation { property: "y"; duration: Theme.animMed; easing.type: Easing.OutCubic }
            }

            Repeater {
                model: ScriptModel { values: root.devices }
                delegate: DeviceRow {
                    required property var modelData
                    device: modelData
                    width: rows.width
                    height: implicitHeight
                    panelOpen: root.visible
                    expanded: root.expandedDevice === modelData
                    onPairRequested: root.pair(modelData)
                    onExpandRequested: on => {
                        if (on) root.expandedDevice = modelData;
                        else if (expanded) root.expandedDevice = null;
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
        visible: root.devices.length === 0
        horizontalAlignment: Text.AlignHCenter
        text: root.blocked ? "Bluetooth is blocked (airplane mode or a hardware switch)"
            : root.adapter?.state === BluetoothAdapterState.Enabling ? "Turning on…"
            : !root.on ? "Bluetooth is off"
            : "Looking for devices…"
        wrapMode: Text.Wrap
        color: Theme.textDim
    }
}

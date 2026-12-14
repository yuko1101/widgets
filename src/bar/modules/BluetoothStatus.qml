import QtQuick
import Quickshell.Bluetooth
import qs.config
import qs.components
import qs.bluetooth

// Bluetooth state via BlueZ. Hidden without an adapter
// Click: open the Bluetooth panel (switch, paired devices, devices nearby)
// (Not named Bluetooth.qml: that would hide the Bluetooth singleton)
Chip {
    id: root

    required property var window

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property bool connected: on && adapter.devices.values.some(d => d.connected)

    padding: 2   // sits tightly next to Wi-Fi, brightness and volume
    opensMenu: true
    onClicked: panel.toggle()
    visible: adapter !== null

    Icon {
        parts: Icons.bluetooth(root.connected)
        color: root.on ? Theme.text : Theme.textFaint
    }

    BluetoothPanel {
        id: panel
        anchorItem: root
        ownerWindow: root.window
    }
}

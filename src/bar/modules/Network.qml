import QtQuick
import Quickshell.Networking
import qs.config
import qs.components
import qs.network

// Network state via NetworkManager
// Click: open the network panel (Wi-Fi switch, networks in range)
Chip {
    id: root

    required property var window

    padding: 2   // Wi-Fi, brightness and volume sit tightly together
    opensMenu: true
    onClicked: panel.toggle()

    readonly property var devices: Networking.devices.values
    readonly property var wifiDev: devices.find(d => d.type === DeviceType.Wifi && d.connected) ?? null
    readonly property var wiredDev: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifiNet: wifiDev ? (wifiDev.networks.values.find(n => n.connected) ?? null) : null
    readonly property bool online: !!wiredDev || !!wifiDev

    visible: devices.length > 0

    Icon {
        parts: root.wiredDev ? Icons.ethernet()
             : Icons.wifi(root.wifiNet?.signalStrength ?? 0, !!root.wifiNet)
        color: root.online ? Theme.text : Theme.textFaint
    }

    NetworkPanel {
        id: panel
        anchorItem: root
        ownerWindow: root.window
    }
}

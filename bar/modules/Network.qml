import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.config
import qs.components

// Network state via NetworkManager (click toggles the SSID)
Chip {
    id: root
    padding: 2   // Wi-Fi, brightness and volume sit tightly together

    property bool showName: false
    onClicked: showName = !showName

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
    Label {
        visible: root.showName && text.length > 0
        text: root.wiredDev ? root.wiredDev.name : (root.wifiNet?.name ?? "")
        Layout.maximumWidth: 140
    }
}

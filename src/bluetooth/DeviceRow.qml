import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.config
import qs.components

// One Bluetooth device in the Bluetooth panel
//
// - Click: connect a paired device, pair and connect a new one, show the actions of the
//   connected one
// - "⋯" (or right-click) on a paired device: Connect / Disconnect / Forget
Rectangle {
    id: root

    required property var device           // BluetoothDevice
    property bool expanded: false          // owned by the panel, so only one row is open
    property bool panelOpen: true
    signal expandRequested(bool on)
    signal pairRequested()

    property string error: ""
    property bool confirmForget: false
    // Started here and not finished yet. BlueZ errors are not reported to QML, so a failure is
    // noticed by the device going back to its old state
    property bool pairingHere: false
    property bool connectingHere: false

    readonly property bool connected: device.connected
    readonly property bool busy: device.pairing || pairingHere
                              || device.state === BluetoothDeviceState.Connecting
                              || device.state === BluetoothDeviceState.Disconnecting

    readonly property string status: {
        if (device.pairing || pairingHere) return "Pairing…";
        if (device.state === BluetoothDeviceState.Connecting) return "Connecting…";
        if (device.state === BluetoothDeviceState.Disconnecting) return "Disconnecting…";
        if (connected)
            return device.batteryAvailable ? `Connected · ${Math.round(device.battery * 100)}%` : "Connected";
        if (error) return error;
        return device.paired ? "Paired" : "";
    }

    function connectDevice() {
        error = "";
        expandRequested(false);
        connectingHere = true;
        device.connect();
    }

    function startPairing() {
        error = "";
        pairingHere = true;
        pairRequested();
    }

    function cancelPairing() {
        pairingHere = false;
        if (device.pairing) device.cancelPair();
    }

    function activate() {
        if (busy) return;
        if (connected) expandRequested(!expanded);
        else if (device.paired) connectDevice();
        else startPairing();
    }

    // "paired" can arrive slightly after the pairing call has returned
    Timer {
        id: pairingResult
        interval: 400
        onTriggered: {
            if (!root.pairingHere) return;
            root.pairingHere = false;
            if (!root.device.paired) {
                root.error = "Could not pair";
                return;
            }
            root.device.trusted = true;   // lets the device reconnect by itself later
            if (!root.device.connected) root.connectDevice();
        }
    }

    Connections {
        target: root.device

        function onPairingChanged() {
            if (!root.device.pairing && root.pairingHere) pairingResult.restart();
        }
        function onStateChanged() {
            if (!root.connectingHere) return;
            if (root.device.state === BluetoothDeviceState.Connecting) return;
            root.connectingHere = false;
            if (!root.device.connected) root.error = "Could not connect";
        }
        function onConnectedChanged() {
            if (root.device.connected) root.error = "";
        }
    }

    onExpandedChanged: confirmForget = false
    onPanelOpenChanged: if (!panelOpen) error = ""

    implicitHeight: header.height + (expanded ? actions.implicitHeight + 10 : 0)
    Behavior on implicitHeight { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
    clip: true
    radius: 10
    color: connected ? Theme.accentSoft
         : hover.hovered || expanded ? Theme.hoverColor
         : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    HoverHandler { id: hover }

    // ---- Type, name, status ----
    Item {
        id: header
        width: parent.width
        height: 42

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: m => {
                if (m.button === Qt.LeftButton) root.activate();
                else if (root.device.paired && !root.busy) root.expandRequested(!root.expanded);
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 10

            Icon {
                parts: Icons.bluetoothDevice(root.device.icon)
                size: 16
                color: root.connected ? Theme.accent : Theme.text
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    Layout.fillWidth: true
                    text: root.device.name
                    textFormat: Text.PlainText   // the name comes from the other device
                }
                Label {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.status
                    font.pixelSize: Theme.fontSizeSmall
                    color: root.error && !root.busy && !root.connected ? Theme.danger : Theme.textDim
                }
            }
            // "⋯" while hovering a paired device, "×" to cancel while pairing
            Item {
                id: slot
                readonly property bool cancels: root.pairingHere
                readonly property bool shown: cancels
                    || root.device.paired && !root.busy && (hover.hovered || root.expanded)
                implicitWidth: 22
                implicitHeight: 22
                visible: shown

                Rectangle {
                    anchors.fill: parent
                    radius: 11
                    color: slotMouse.containsMouse ? Theme.pressedColor : "transparent"
                }
                Icon {
                    anchors.centerIn: parent
                    parts: slot.cancels ? Icons.close() : Icons.more()
                    size: 14
                    color: Theme.textDim
                }
                MouseArea {
                    id: slotMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: slot.cancels ? root.cancelPairing() : root.expandRequested(!root.expanded)
                }
            }
        }
    }

    // ---- Actions ----
    RowLayout {
        id: actions
        x: 10
        anchors.top: header.bottom
        width: parent.width - 20
        spacing: 6
        visible: root.expanded

        ActionButton {
            text: root.connected ? "Disconnect" : "Connect"
            primary: !root.connected
            onClicked: {
                if (!root.connected) { root.connectDevice(); return; }
                root.expandRequested(false);
                root.device.disconnect();
            }
        }
        // Asks once more, since the device has to be paired again afterwards
        ActionButton {
            visible: root.device.paired
            text: root.confirmForget ? "Forget this device?" : "Forget"
            danger: root.confirmForget
            onClicked: {
                if (!root.confirmForget) { root.confirmForget = true; return; }
                root.expandRequested(false);
                root.device.forget();
            }
        }
        Item { Layout.fillWidth: true }
    }
}

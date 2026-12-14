import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.config
import qs.components

// One Wi-Fi network in the network panel
//
// - Click: connect to saved and open networks, ask for the password of other ones, show the
//   actions of the connected one
// - "⋯" (or right-click) on a saved network: Connect / Disconnect / Forget
Rectangle {
    id: root

    required property var network          // WifiNetwork
    property bool expanded: false          // owned by the panel, so only one row is open
    property bool panelOpen: true
    signal expandRequested(bool on)

    property string error: ""
    property bool askAgain: false          // the saved password was rejected
    property bool confirmForget: false
    // The profile was created by the password typed here and has not worked yet
    property bool unproven: false

    readonly property bool connected: network.connected
    readonly property bool busy: network.stateChanging
    readonly property bool isOpen: network.security === WifiSecurityType.Open
                                || network.security === WifiSecurityType.Owe
    readonly property bool usesPassword: network.security === WifiSecurityType.WpaPsk
                                      || network.security === WifiSecurityType.Wpa2Psk
                                      || network.security === WifiSecurityType.Sae
    readonly property bool needsPassword: usesPassword && !connected && !busy && (!network.known || askAgain)
    // 802.1X, WEP, …: need more than a password, so they have to be set up elsewhere first
    readonly property bool unsupported: !network.known && !isOpen && !usesPassword

    readonly property string status: {
        if (network.state === ConnectionState.Connecting) return "Connecting…";
        if (network.state === ConnectionState.Disconnecting) return "Disconnecting…";
        if (connected) {
            if (Networking.connectivity === NetworkConnectivity.Portal) return "Sign-in required";
            if (Networking.connectivity === NetworkConnectivity.Limited) return "Connected, no internet";
            return "Connected";
        }
        if (error) return error;
        return network.known ? "Saved" : "";
    }

    function connectSaved() {
        error = "";
        expandRequested(false);
        network.connect();
    }

    function submitPassword() {
        if (!password.acceptable) return;
        const psk = password.text;
        error = "";
        unproven = !network.known;
        askAgain = false;
        expandRequested(false);   // also clears the field
        network.connectWithPsk(psk);
    }

    function activate() {
        if (busy) return;
        if (connected || needsPassword || unsupported) expandRequested(!expanded);
        else connectSaved();
    }

    onExpandedChanged: {
        confirmForget = false;
        password.clear();
        password.revealed = false;
        if (expanded && needsPassword) password.forceActiveFocus();
    }
    // The field can appear later than the row opens, e.g. once a failed attempt has ended
    onNeedsPasswordChanged: if (expanded && needsPassword) password.forceActiveFocus()
    onPanelOpenChanged: if (!panelOpen) error = ""

    Connections {
        target: root.network

        function onConnectionFailed(reason) {
            const badPassword = reason === ConnectionFailReason.NoSecrets;
            root.error = badPassword ? "Wrong password"
                : reason === ConnectionFailReason.WifiAuthTimeout ? "Timed out"
                : reason === ConnectionFailReason.WifiNetworkLost ? "Out of range"
                : "Could not connect";
            // NetworkManager keeps the profile even if it never worked, and would go on
            // retrying it: drop a new one, ask again for the password of an older one
            if (root.unproven) root.network.forget();
            else if (badPassword) root.askAgain = true;
            root.unproven = false;
            if (badPassword && root.panelOpen) root.expandRequested(true);
        }

        function onConnectedChanged() {
            if (!root.network.connected) return;
            root.error = "";
            root.askAgain = false;
            root.unproven = false;
        }
    }

    implicitHeight: header.height + (expanded ? details.implicitHeight + 10 : 0)
    Behavior on implicitHeight { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
    clip: true
    radius: 10
    color: connected ? Theme.accentSoft
         : hover.hovered || expanded ? Theme.hoverColor
         : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    HoverHandler { id: hover }

    // ---- Name, status, signal ----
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
                else if (root.network.known) root.expandRequested(!root.expanded);
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 10

            Icon {
                parts: Icons.wifi(root.network.signalStrength, true)
                size: 16
                color: root.connected ? Theme.accent : Theme.text
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    Layout.fillWidth: true
                    text: root.network.name
                    textFormat: Text.PlainText   // the name comes from whoever runs the access point
                }
                Label {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.status
                    font.pixelSize: Theme.fontSizeSmall
                    color: root.error && !root.busy && !root.connected ? Theme.danger : Theme.textDim
                }
            }
            // Lock, replaced by "⋯" while hovering a saved network
            Item {
                id: slot
                readonly property bool showMore: root.network.known && !root.busy && (hover.hovered || root.expanded)
                implicitWidth: 22
                implicitHeight: 22

                Icon {
                    anchors.centerIn: parent
                    visible: !root.isOpen && !slot.showMore
                    parts: Icons.lock()
                    size: 12
                    color: Theme.textFaint
                }
                Rectangle {
                    anchors.fill: parent
                    visible: slot.showMore
                    radius: 11
                    color: moreMouse.containsMouse ? Theme.pressedColor : "transparent"
                }
                Icon {
                    anchors.centerIn: parent
                    visible: slot.showMore
                    parts: Icons.more()
                    size: 14
                    color: Theme.textDim
                }
                MouseArea {
                    id: moreMouse
                    anchors.fill: parent
                    enabled: slot.showMore
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expandRequested(!root.expanded)
                }
            }
        }
    }

    // ---- Password / actions ----
    ColumnLayout {
        id: details
        x: 10
        anchors.top: header.bottom
        width: parent.width - 20
        spacing: 8
        visible: root.expanded

        RowLayout {
            Layout.fillWidth: true
            visible: root.needsPassword
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 28
                radius: 8
                color: Theme.hoverColor
                border.width: 1
                border.color: root.error ? Theme.danger : password.activeFocus ? Theme.accent : Theme.border

                TextInput {
                    id: password

                    property bool revealed: false
                    // WPA passphrases have 8–63 characters (64 = raw hex key); WPA3 has no minimum
                    readonly property bool acceptable: root.network.security === WifiSecurityType.Sae
                        ? length > 0 : length >= 8 && length <= 64

                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 30
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    echoMode: revealed ? TextInput.Normal : TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.accentFg

                    onAccepted: root.submitPassword()
                    Keys.onEscapePressed: root.expandRequested(false)
                }
                Label {
                    anchors.fill: password
                    visible: password.length === 0
                    text: "Password"
                    color: Theme.textFaint
                }
                Icon {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    parts: password.revealed ? Icons.eyeOff() : Icons.eye()
                    size: 14
                    color: Theme.textDim

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: password.revealed = !password.revealed
                    }
                }
            }
            ActionButton {
                text: "Connect"
                primary: true
                enabled: password.acceptable
                onClicked: root.submitPassword()
            }
        }

        Label {
            Layout.fillWidth: true
            visible: root.unsupported
            text: "This network needs more than a password. Set it up in your network settings first."
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeSmall + 1
            color: Theme.textDim
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.network.known
            spacing: 6

            ActionButton {
                visible: !root.connected && !root.needsPassword
                text: "Connect"
                primary: true
                onClicked: root.connectSaved()
            }
            ActionButton {
                visible: root.connected
                text: "Disconnect"
                onClicked: {
                    root.expandRequested(false);
                    root.network.disconnect();
                }
            }
            // Asks once more, since the saved password is lost
            ActionButton {
                text: root.confirmForget ? "Forget this network?" : "Forget"
                danger: root.confirmForget
                onClicked: {
                    if (!root.confirmForget) { root.confirmForget = true; return; }
                    root.expandRequested(false);
                    root.askAgain = false;
                    root.network.forget();
                }
            }
            Item { Layout.fillWidth: true }
        }
    }

    component ActionButton: Rectangle {
        id: button
        property string text
        property bool primary: false
        property bool danger: false
        signal clicked()

        implicitWidth: buttonLabel.implicitWidth + 24
        implicitHeight: 28
        radius: 8
        opacity: enabled ? 1 : 0.4
        color: primary ? Theme.accent : buttonMouse.containsMouse ? Theme.pressedColor : Theme.hoverColor
        Behavior on color { ColorAnimation { duration: Theme.animFast } }

        Label {
            id: buttonLabel
            anchors.centerIn: parent
            text: button.text
            font.pixelSize: Theme.fontSizeSmall + 1
            color: button.primary ? Theme.accentFg : button.danger ? Theme.danger : Theme.text
        }
        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }
}

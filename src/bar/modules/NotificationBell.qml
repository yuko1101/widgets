import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.notifications

// Notification bell
// Left-click: open the notification center  Right-click: toggle Do Not Disturb
// Shows a badge with the unread count; a crossed-out bell while Do Not Disturb is on
Chip {
    id: root

    required property var window

    padding: 2
    opensMenu: true

    onClicked: m => {
        if (m.button === Qt.RightButton) Notifs.setDnd(!Notifs.dnd);
        else center.toggle();
    }

    Item {
        implicitWidth: Theme.iconSize
        implicitHeight: Theme.iconSize

        Icon {
            anchors.centerIn: parent
            parts: Notifs.dnd ? Icons.bellOff() : Icons.bell()
            color: Notifs.dnd ? Theme.textDim : Theme.text
        }

        // Unread badge
        Rectangle {
            visible: Notifs.unread > 0
            x: parent.width - width / 2 - 1
            y: -3
            width: Math.max(height, badgeText.implicitWidth + 6)
            height: 11
            radius: height / 2
            color: Theme.accent

            Text {
                id: badgeText
                anchors.centerIn: parent
                text: Notifs.unread > 9 ? "9+" : Notifs.unread
                font.family: Theme.monoFamily
                font.pixelSize: 8
                font.weight: Font.Bold
                color: Theme.accentFg
            }
        }
    }

    NotificationCenter {
        id: center
        anchorItem: root
        ownerWindow: root.window
    }
}

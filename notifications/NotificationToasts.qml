import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.config
import qs.components
import qs.services

// Notification toasts, stacked at the top right below the bar (newest on top)
//
// - Auto-hide after the notification's timeout (Notifs.timeoutOf); the timer pauses while hovered
// - Critical notifications stay until closed
// - Only the cards take input (mask); the rest of the window lets clicks through
PanelWindow {
    id: root

    readonly property int cardWidth: 360
    readonly property int pad: 14   // room for the shadow

    anchors { top: true; right: true }
    margins.right: Theme.outerGap + Theme.edgePadding - pad
    // Respect exclusive zones so the stack starts right below the bar
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0

    implicitWidth: cardWidth + pad * 2
    implicitHeight: Math.max(1, list.contentHeight + pad * 2)
    color: "transparent"
    visible: Notifs.popups.length > 0 || list.count > 0

    WlrLayershell.namespace: "widgets-notifications"
    WlrLayershell.layer: WlrLayer.Overlay

    mask: Region { item: list }

    ListView {
        id: list

        x: root.pad
        y: root.pad - 6
        width: root.cardWidth
        height: contentHeight
        spacing: 8
        interactive: false

        // ScriptModel diffs the array, so existing toasts keep their delegate (and timer)
        model: ScriptModel { values: Notifs.popups }

        delegate: Item {
            id: toast
            required property var modelData
            width: ListView.view.width
            height: card.implicitHeight

            RectangularShadow {
                anchors.fill: card
                radius: card.radius
                blur: 14
                offset.y: 3
                color: Qt.rgba(0, 0, 0, 0.4)
            }

            NotificationCard {
                id: card
                notification: toast.modelData
                width: parent.width
            }

            Timer {
                readonly property int timeout: Notifs.timeoutOf(toast.modelData)
                interval: timeout
                running: timeout > 0 && !card.hovered
                onTriggered: Notifs.hidePopup(toast.modelData)
            }
        }

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: root.cardWidth; to: 0; duration: Theme.animSlow; easing.type: Easing.OutCubic }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.animMed }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; to: root.cardWidth; duration: Theme.animMed; easing.type: Easing.InCubic }
                NumberAnimation { property: "opacity"; to: 0; duration: Theme.animMed }
            }
        }
        // Also finish x / opacity here: a toast pushed down while its add animation is still
        // running would otherwise stay half-transparent
        displaced: Transition {
            ParallelAnimation {
                NumberAnimation { property: "y"; duration: Theme.animMed; easing.type: Easing.OutCubic }
                NumberAnimation { property: "x"; to: 0; duration: Theme.animMed; easing.type: Easing.OutCubic }
                NumberAnimation { property: "opacity"; to: 1; duration: Theme.animMed }
            }
        }
    }
}

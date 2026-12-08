import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.config
import qs.services

// One notification: icon, app name + age, summary, body, action buttons, close button.
// Used by the toasts, the notification center and its history tab.
//
//   NotificationCard { notification: n; width: 360 }
//   NotificationCard { notification: entry; logged: true }   // an entry of Notifs.log
//
// A logged card's actions work only while its notification is alive (Notifs.liveOf()).
Rectangle {
    id: root

    required property var notification
    readonly property var n: notification
    property bool logged: false
    // The live Notification behind the card (null once a logged one has been closed)
    readonly property var liveN: logged ? Notifs.liveOf(notification) : notification
    readonly property bool hasDefault: (n?.actions ?? []).some(a => a.identifier === "default")
    readonly property bool critical: n?.urgency === NotificationUrgency.Critical
    readonly property bool hovered: hover.hovered

    // Turn an image / icon value into a loadable URL, or "" when it cannot be shown.
    // Theme icon names (also sent as "image://icon/<name>") are checked against the theme,
    // since a missing one would render as a checkerboard
    function resolve(src): string {
        if (!src) return "";
        if (src.startsWith("image://icon/")) return Quickshell.iconPath(src.slice(13).split("?")[0], true);
        if (src.startsWith("/")) return "file://" + src;
        if (src.includes("://")) return src;
        return Quickshell.iconPath(src, true);
    }

    // Action buttons other than the default one (that one is the click on the card)
    readonly property var buttons: (n?.actions ?? []).filter(a => a.identifier !== "default")

    implicitHeight: content.implicitHeight + 24
    radius: 12
    color: Theme.surfaceStrong
    border.color: critical ? Theme.danger : Theme.border
    border.width: 1

    HoverHandler { id: hover }
    // Click on the card: default action (declared first so the buttons above it take their own clicks)
    MouseArea {
        anchors.fill: parent
        cursorShape: root.logged && !(root.liveN && root.hasDefault) ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: root.logged ? Notifs.invokeLogged(root.n, "default") : Notifs.activate(root.n)
    }

    // Accent strip on the left for critical notifications
    Rectangle {
        visible: root.critical
        x: 1
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: parent.height - 24
        radius: 1.5
        color: Theme.danger
    }

    RowLayout {
        id: content
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 10

        // Image sent with the notification, otherwise the app icon
        IconImage {
            Layout.alignment: Qt.AlignTop
            implicitSize: 32
            // Hide icons that the theme lists but cannot load (they would render as a checkerboard)
            visible: source != "" && status !== Image.Error
            source: root.resolve(root.n?.image) || root.resolve(root.n?.appIcon)
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Label {
                    text: root.n?.appName ?? ""
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textDim
                    Layout.fillWidth: true
                }
                Label {
                    text: {
                        clock.date;   // re-evaluate every minute
                        const s = (Date.now() - (root.logged ? root.n.time : Notifs.timeOf(root.n))) / 1000;
                        return s < 60 ? "now" : s < 3600 ? `${Math.floor(s / 60)}m`
                             : s < 86400 ? `${Math.floor(s / 3600)}h` : `${Math.floor(s / 86400)}d`;
                    }
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textFaint
                }
                // Close
                Item {
                    implicitWidth: 16
                    implicitHeight: 16
                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: closeHover.hovered ? Theme.hoverColor : "transparent"
                    }
                    Icon {
                        anchors.centerIn: parent
                        parts: Icons.close()
                        size: 11
                        color: closeHover.hovered ? Theme.text : Theme.textDim
                    }
                    HoverHandler { id: closeHover }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.logged ? Notifs.removeFromLog(root.n) : Notifs.dismiss(root.n)
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                text: root.n?.summary ?? ""
                font.weight: Font.DemiBold
                visible: text.length > 0
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.n?.body ?? ""
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                color: Theme.textDim
                linkColor: Theme.accent
                onLinkActivated: link => Qt.openUrlExternally(link)
            }

            // Actions
            RowLayout {
                visible: root.buttons.length > 0
                Layout.topMargin: 6
                spacing: 6

                Repeater {
                    model: root.buttons
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool usable: !root.logged || root.liveN !== null
                        opacity: usable ? 1 : 0.4
                        implicitWidth: actionLabel.implicitWidth + 20
                        implicitHeight: 24
                        radius: 8
                        color: usable && actionHover.hovered ? Theme.pressedColor : Theme.hoverColor

                        Label {
                            id: actionLabel
                            anchors.centerIn: parent
                            text: modelData.text
                            font.pixelSize: Theme.fontSizeSmall + 1
                        }
                        HoverHandler { id: actionHover }
                        MouseArea {
                            anchors.fill: parent
                            enabled: usable
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.logged) {
                                    Notifs.invokeLogged(root.n, modelData.identifier);
                                } else {
                                    modelData.invoke();
                                    Notifs.dismiss(root.n);
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.config
import qs.services

// One notification: icon, app name + age, summary, body, action buttons, close button.
// Used by both the toasts and the notification center.
//
//   NotificationCard { notification: n; width: 360 }
Rectangle {
    id: root

    required property var notification
    readonly property var n: notification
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
        cursorShape: Qt.PointingHandCursor
        onClicked: Notifs.activate(root.n)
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

    // Glassy highlight
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.sheen }
            GradientStop { position: 0.5; color: "transparent" }
        }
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
                        const s = (Date.now() - Notifs.timeOf(root.n)) / 1000;
                        return s < 60 ? "now" : s < 3600 ? `${Math.floor(s / 60)}m` : `${Math.floor(s / 3600)}h`;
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
                        onClicked: Notifs.dismiss(root.n)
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
                        implicitWidth: actionLabel.implicitWidth + 20
                        implicitHeight: 24
                        radius: 8
                        color: actionHover.hovered ? Theme.pressedColor : Theme.hoverColor

                        Label {
                            id: actionLabel
                            anchors.centerIn: parent
                            text: modelData.text
                            font.pixelSize: Theme.fontSizeSmall + 1
                        }
                        HoverHandler { id: actionHover }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                modelData.invoke();
                                Notifs.dismiss(root.n);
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

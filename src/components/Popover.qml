import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config

// Hover popover: a small read-only card shown below a bar item while it is hovered
//
//   Popover { anchorItem: chip; shown: chip.hovered; Label { text: "…" } }
//
// A plain PopupWindow without a grab (see the AGENTS.md pitfall about grabs). Its input
// region is empty, so the pointer passes through it and it never steals hover or clicks.
// It opens after a short delay so it does not flash while the pointer moves across the bar.
PopupWindow {
    id: root

    required property Item anchorItem
    property bool shown: false
    property int openDelay: 350
    property real contentWidth: 260
    default property alias content: body.data

    // True while the card is (being) shown, after the open delay
    property bool open: false

    readonly property int gap: 6
    readonly property int padding: 14
    // Transparent margin around the card, for the shadow
    readonly property int shadowMargin: 16

    // Hidden while a menu is open, so it never covers the menu
    readonly property bool wanted: shown && Popups.active === null
    onWantedChanged: {
        if (wanted) openTimer.restart();
        else { openTimer.stop(); open = false; }
    }
    Timer {
        id: openTimer
        interval: root.openDelay
        onTriggered: root.open = true
    }

    // Centered below the item; the compositor slides it back inside the screen if needed
    anchor.item: anchorItem
    anchor.rect.x: 0
    anchor.rect.y: 0
    anchor.rect.width: anchorItem.width
    anchor.rect.height: anchorItem.height + gap - shadowMargin
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom

    implicitWidth: card.width + shadowMargin * 2
    implicitHeight: card.height + shadowMargin * 2
    color: "transparent"
    // Stays mapped until the fade-out has finished
    visible: open || card.opacity > 0

    mask: Region {}
    BackgroundEffect.blurRegion: Region { item: card; radius: card.radius }

    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        blur: 16
        offset.y: 4
        color: Qt.rgba(0, 0, 0, 0.45)
        opacity: card.opacity
    }

    Rectangle {
        id: card

        x: root.shadowMargin
        // Slides down slightly when opening (rests on a whole pixel)
        y: root.shadowMargin - (root.open ? 0 : 4)
        width: root.contentWidth + root.padding * 2
        height: Math.ceil(body.implicitHeight) + root.padding * 2
        radius: 14
        color: Theme.surfaceStrong
        border.color: Theme.border
        border.width: 1

        opacity: root.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        Behavior on y { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic } }

        ColumnLayout {
            id: body
            x: root.padding
            y: root.padding
            width: root.contentWidth
            spacing: 12
        }
    }
}

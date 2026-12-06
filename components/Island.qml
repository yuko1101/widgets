import QtQuick
import QtQuick.Layouts
import qs.config

// Translucent "island". Hides itself when all of its content is hidden
Rectangle {
    id: root

    default property alias content: layout.data
    property alias spacing: layout.spacing

    readonly property bool hasContent: layout.implicitWidth > 0

    // For right-aligned islands a fractional width becomes a fractional x, so round it up
    implicitWidth: hasContent ? Math.ceil(layout.implicitWidth) + Theme.islandPadding * 2 : 0
    implicitHeight: Theme.barHeight
    width: implicitWidth
    height: implicitHeight

    visible: hasContent
    radius: Theme.radius
    color: Theme.islands ? Theme.surface : "transparent"
    border.color: Theme.border
    border.width: Theme.islands ? 1 : 0

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic }
    }

    // A faint highlight along the top for a glassy look
    Rectangle {
        visible: Theme.islands
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.sheen }
            GradientStop { position: 0.55; color: "transparent" }
        }
    }

    // Which side to align the content to: Qt.AlignLeft / Qt.AlignHCenter / Qt.AlignRight
    // When the content width changes (e.g. the window title), items at the aligned edge stay put.
    // With center alignment the whole content slides sideways during the width animation
    property int alignment: Qt.AlignHCenter

    RowLayout {
        id: layout
        x: root.alignment === Qt.AlignLeft ? Theme.islandPadding
         : root.alignment === Qt.AlignRight ? root.width - width - Theme.islandPadding
         : Math.round((root.width - width) / 2)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing
    }
}

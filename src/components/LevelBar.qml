import QtQuick
import qs.config

// Thin vertical bar (0..1) placed right of an icon. Fills from the bottom by the value
//
//   LevelBar { value: 0.4; color: Theme.accent }
Rectangle {
    id: root

    property real value: 0
    // color is the fill color. The track (unused part) is trackColor
    property color fillColor: Theme.accent
    property color trackColor: Theme.textFaint
    property int duration: Theme.animFast   // short: every animation frame redraws the whole bar

    implicitWidth: 3
    implicitHeight: 12
    radius: width / 2
    color: trackColor

    property real animatedValue: value
    Behavior on animatedValue { NumberAnimation { duration: root.duration; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: Math.max(width, parent.height * Math.max(0, Math.min(1, root.animatedValue)))
        radius: width / 2
        color: root.fillColor
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }
}

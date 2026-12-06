import QtQuick
import QtQuick.Shapes
import qs.config

// Circular progress (0..1). Fills clockwise from 12 o'clock
//
//   Ring { value: 0.42; color: Theme.accent; Icon { anchors.centerIn: parent; ... } }
Item {
    id: root

    property real value: 0
    property real thickness: 2
    property color color: Theme.accent
    property color trackColor: Theme.textFaint
    default property alias content: inner.data

    // An odd size puts the center on a pixel center, so odd-sized icons inside stay sharp
    implicitWidth: 17
    implicitHeight: 17

    property real animatedValue: value
    Behavior on animatedValue { NumberAnimation { duration: Theme.animSlow; easing.type: Easing.OutCubic } }

    readonly property real radius: Math.min(width, height) / 2 - thickness / 2

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // Track (unused part)
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.trackColor
            strokeWidth: root.thickness
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.radius; radiusY: root.radius
                startAngle: 0; sweepAngle: 360
            }
        }
        // Value part
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.color
            strokeWidth: root.thickness
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.radius; radiusY: root.radius
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, root.animatedValue))
            }
        }
    }

    Item { id: inner; anchors.fill: parent }
}

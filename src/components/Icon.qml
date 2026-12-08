import QtQuick
import QtQuick.Shapes
import qs.config

// SVG path icon
//
// Renders the parts array (24x24 grid) returned by config/Icons.qml as vectors.
// No font involved, so the shape's center is exactly the Item's center.
//
//   Icon { parts: Icons.cpu(); size: 14 }
Item {
    id: root

    property var parts: []
    property real size: Theme.iconSize
    property color color: Theme.text
    property color dimColor: Theme.textFaint
    // Stroke width on the 24 grid. Relatively thicker at small sizes so it doesn't collapse
    property real strokeWidth: size < 14 ? 2.2 : 2

    implicitWidth: size
    implicitHeight: size

    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Repeater {
        model: root.parts

        delegate: Shape {
            id: part
            required property var modelData

            readonly property bool isFill: modelData.fill === true
            readonly property color tint: modelData.color !== undefined ? modelData.color
                                        : modelData.dim ? root.dimColor
                                        : root.color

            width: 24
            height: 24
            scale: root.size / 24
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: part.isFill ? part.tint : "transparent"
                strokeColor: part.isFill ? "transparent" : part.tint
                strokeWidth: part.isFill ? 0 : (part.modelData.width ?? root.strokeWidth)
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: part.modelData.d }
            }
        }
    }
}

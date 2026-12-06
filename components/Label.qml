import QtQuick
import qs.config

Text {
    property bool mono: false
    font.family: mono ? Theme.monoFamily : Theme.fontFamily
    font.pixelSize: Theme.fontSize
    font.weight: Font.Medium
    color: Theme.text
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
}

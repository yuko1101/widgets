import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.WindowManager
import qs.config
import qs.components

// Generic workspace indicator based on ext-workspace-v1
// (works on compositors that support it: niri / sway / Hyprland / labwc, …)
Item {
    id: root

    required property ShellScreen screen

    readonly property var projection: WindowManager.screenProjection(screen)
    readonly property var windowsets: {
        const list = Array.from(projection?.windowsets ?? []);
        const coord = w => Array.from(w.coordinates ?? []);
        return list.filter(w => w.shouldDisplay).sort((a, b) => {
            // Sort lexicographically by ext-workspace coordinates (e.g. [0, 2])
            const ca = coord(a), cb = coord(b);
            for (let i = 0; i < Math.max(ca.length, cb.length); i++) {
                const d = (ca[i] ?? 0) - (cb[i] ?? 0);
                if (d !== 0) return d;
            }
            return String(a.name).localeCompare(String(b.name), undefined, { numeric: true });
        });
    }

    visible: windowsets.length > 0
    implicitWidth: row.implicitWidth + 8
    implicitHeight: Theme.chipHeight

    // Scroll to the previous / next workspace
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => {
            if (e.angleDelta.y === 0) return;   // sent around a scroll gesture; not a direction
            const ws = root.windowsets;
            const cur = ws.findIndex(w => w.active);
            const next = cur + (e.angleDelta.y < 0 ? 1 : -1);
            if (next >= 0 && next < ws.length && ws[next].canActivate)
                ws[next].activate();
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Repeater {
            model: root.windowsets

            delegate: Rectangle {
                id: ws
                required property var modelData
                required property int index

                readonly property bool active: modelData.active
                readonly property bool urgent: modelData.urgent
                readonly property bool hovered: hover.containsMouse

                anchors.verticalCenter: parent.verticalCenter
                height: 20
                width: active ? 36 : 20
                radius: height / 2
                color: active ? Theme.accent
                     : urgent ? Theme.danger
                     : hovered ? Theme.pressedColor
                     : Theme.hoverColor

                Behavior on width { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                Behavior on color { ColorAnimation { duration: Theme.animFast } }

                Text {
                    anchors.centerIn: parent
                    // Show the index when the name is missing / too long
                    text: {
                        const n = ws.modelData.name ?? "";
                        return n.length > 0 && n.length <= 3 ? n : String(ws.index + 1);
                    }
                    font.family: Theme.monoFamily
                    font.pixelSize: Theme.fontSizeSmall + 1
                    font.weight: ws.active ? Font.Bold : Font.Medium
                    color: ws.active ? Theme.accentFg : ws.urgent ? Theme.accentFg : Theme.textDim
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (ws.modelData.canActivate) ws.modelData.activate()
                }
            }
        }
    }
}

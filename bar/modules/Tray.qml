import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.config
import qs.components

// StatusNotifierItem tray
RowLayout {
    id: root

    required property var window

    spacing: 0
    visible: SystemTray.items.values.length > 0

    Repeater {
        model: SystemTray.items

        delegate: Chip {
            id: item
            required property SystemTrayItem modelData
            padding: 5
            opensMenu: true

            onClicked: m => {
                if (m.button === Qt.LeftButton && !modelData.onlyMenu) modelData.activate();
                else if (m.button === Qt.MiddleButton) modelData.secondaryActivate();
                else if (modelData.hasMenu) menu.toggle();
            }
            onWheel: w => modelData.scroll(w.angleDelta.y, false)

            IconImage {
                implicitSize: 16
                source: {
                    let icon = item.modelData.icon;
                    // Resolve icons in "name?path=/dir" form
                    if (icon.includes("?path=")) {
                        const [name, path] = icon.split("?path=");
                        icon = `file://${path}/${name.slice(name.lastIndexOf("/") + 1)}`;
                    }
                    return icon;
                }
            }

            // Custom-styled context menu
            TrayMenu {
                id: menu
                menuHandle: item.modelData.menu
                anchorItem: item
                ownerWindow: root.window
            }
        }
    }

    Rectangle {
        implicitWidth: 1
        implicitHeight: 16
        color: Theme.border
        Layout.leftMargin: 4
        Layout.rightMargin: 2
    }
}

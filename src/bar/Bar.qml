import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.bar.modules

PanelWindow {
    id: bar

    required property ShellScreen modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    margins { top: Theme.outerGap; left: Theme.outerGap; right: Theme.outerGap }
    implicitHeight: Theme.barHeight
    color: "transparent"

    WlrLayershell.namespace: "widgets-bar"
    WlrLayershell.layer: WlrLayer.Top

    // Ask supporting compositors to blur behind the islands
    BackgroundEffect.blurRegion: Theme.blur ? blurRegion : null
    Region {
        id: blurRegion
        Region { item: leftIsland; radius: Theme.radius }
        Region { item: centerIsland; radius: Theme.radius }
        Region { item: rightIsland; radius: Theme.radius }
    }

    Item {
        id: content
        anchors.fill: parent

        // Put the side margins on each island, not on the layer.
        // Offsetting the layer itself by the margin puts it on half physical pixels at scales like 1.25 (10px → 12.5px),
        // which interpolates the whole shadowed texture and blurs icons and text

        // In the borderless style, apply one soft shadow to everything at once
        layer.enabled: Theme.textShadow
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: Theme.shadowOpacity
            shadowBlur: 0.5
            shadowVerticalOffset: 1
            shadowHorizontalOffset: 0
        }

        // ---- Left: workspaces / active window ----
        Island {
            id: leftIsland
            alignment: Qt.AlignLeft
            anchors.left: parent.left
            anchors.leftMargin: Theme.edgePadding
            anchors.verticalCenter: parent.verticalCenter

            Workspaces { screen: bar.screen }
            ActiveWindow {
                maxWidth: Math.max(0, bar.width / 2 - centerIsland.width / 2 - 140)
            }
        }

        // ---- Center: clock / media ----
        Island {
            id: centerIsland
            anchors.centerIn: parent

            Clock {}
            Media { window: bar }
        }

        // ---- Right: tray / system ----
        Island {
            id: rightIsland
            alignment: Qt.AlignRight
            anchors.right: parent.right
            anchors.rightMargin: Theme.edgePadding
            anchors.verticalCenter: parent.verticalCenter

            ShelfButton { window: bar }
            Tray { window: bar }
            Resources {}
            NetSpeed {}
            Network { window: bar }
            BluetoothStatus { window: bar }
            ScreenBrightness {}
            Volume {}
            Battery {}
            NotificationBell { window: bar }
        }
    }

    // ---- Clicks while a menu is open ----
    // Like a regular menu, a click outside it only closes the menu and does not trigger the item underneath.
    // (The overlay that catches clicks outside a menu only covers the area below the bar, so this shield catches clicks on the bar)
    // Exception: right-clicks on menu icons pass through,
    //       toggling the same icon's menu (= closing it) or switching straight to another icon's menu
    MouseArea {
        anchors.fill: parent
        z: 100
        enabled: Popups.active !== null
        acceptedButtons: Qt.AllButtons

        onPressed: mouse => {
            if (mouse.button === Qt.RightButton && bar.menuOpenerAt(mouse.x, mouse.y))
                mouse.accepted = false;   // Pass it to the icon below
        }
        // Closing on press disables the shield and can leak the release to the item below, so close on release
        onReleased: Popups.active?.close()
    }

    // Find the menu-opening icon (a Chip with opensMenu: true) at (x, y)
    function menuOpenerAt(x: real, y: real): Item {
        let item = content;
        let p = Qt.point(x, y);
        while (item) {
            if (item.opensMenu === true) return item;
            const child = item.childAt(p.x, p.y);
            if (!child) return null;
            p = item.mapToItem(child, p.x, p.y);
            item = child;
        }
        return null;
    }
}

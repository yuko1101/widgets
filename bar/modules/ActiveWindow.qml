import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.components

// Shows the focused window via wlr-foreign-toplevel-management
Chip {
    id: root

    property real maxWidth: 360
    readonly property var toplevel: ToplevelManager.activeToplevel
    readonly property string title: toplevel?.title ?? ""
    readonly property string appId: toplevel?.appId ?? ""
    // DesktopEntries loads asynchronously after startup, so
    // reference applications.values to re-evaluate when the list updates
    readonly property var entry: {
        const apps = DesktopEntries.applications.values;
        if (!appId || apps.length === 0) return null;
        return DesktopEntries.byId(appId)
            ?? apps.find(e => e.startupClass?.toLowerCase() === appId.toLowerCase())
            ?? DesktopEntries.heuristicLookup(appId);
    }

    visible: title.length > 0 && maxWidth > 60
    interactive: false

    IconImage {
        id: icon
        implicitSize: 16
        // Prefer the .desktop Icon=, otherwise look up the appId as an icon name
        source: root.entry?.icon ? Quickshell.iconPath(root.entry.icon, true)
              : root.appId ? Quickshell.iconPath(root.appId, true)
              : ""
        visible: source != ""
    }

    ColumnLayout {
        spacing: -2
        Label {
            text: root.entry?.name ?? root.appId
            font.pixelSize: Theme.fontSizeSmall - 1
            color: Theme.textDim
            visible: text.length > 0 && text !== root.title
            Layout.maximumWidth: root.maxWidth - 40
        }
        Label {
            text: root.title
            font.pixelSize: Theme.fontSizeSmall + 1
            Layout.maximumWidth: root.maxWidth - 40
        }
    }
}

pragma Singleton

import QtQuick
import Quickshell

// Tracks open popups (menus, etc.) in one place
// - Only one can be open at a time. Opening a new one closes the previous one
Singleton {
    id: root

    // Currently open popup (an object with close())
    property var active: null

    function opened(popup) {
        if (active && active !== popup) active.close();
        active = popup;
    }

    function closed(popup) {
        if (active === popup) active = null;
    }
}

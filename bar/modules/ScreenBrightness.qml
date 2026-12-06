import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// Screen brightness (built-in display)
// Scroll: ±5%  Hover: icon → brightness (%)
// Hidden when there is no backlight (e.g. desktops)
Chip {
    id: root
    padding: 2   // Wi-Fi, brightness and volume sit tightly together

    visible: Brightness.available
    interactive: false
    hoverable: true
    spacing: 1

    onWheel: w => {
        const step = w.angleDelta.y > 0 ? -0.05 : 0.05;   // Reversed direction: angleDelta.y > 0 lowers, < 0 raises
        Brightness.set(Math.round((Brightness.value + step) * 20) / 20);
    }

    // Same "icon + vertical bar on the right" layout as volume
    ValueIcon {
        parts: Icons.sun(Brightness.value)
        value: Brightness.value
        showValue: root.hovered
    }
    LevelBar {
        value: Brightness.value
        fillColor: Theme.accent
        duration: Theme.animFast   // Follow scrolling quickly
    }
}

//@ pragma ShellId widgets
//@ pragma UseQApplication
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// The fixed ShellId keeps Quickshell.statePath() (tray pins, …) stable no matter where the
// config lives, e.g. a new Nix store path on every rebuild when installed via Home Manager.

import QtQuick
import Quickshell
import qs.bar
import qs.notifications

ShellRoot {
    // Create one bar per monitor
    Variants {
        model: Quickshell.screens
        Bar {}
    }

    // Notification toasts (on the first monitor only, to avoid duplicates)
    NotificationToasts {
        screen: Quickshell.screens[0] ?? null
    }
}

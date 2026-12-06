//@ pragma UseQApplication
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

import QtQuick
import Quickshell
import qs.bar

ShellRoot {
    // Create one bar per monitor
    Variants {
        model: Quickshell.screens
        Bar {}
    }
}

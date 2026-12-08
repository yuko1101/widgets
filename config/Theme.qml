pragma Singleton

import QtQuick
import Quickshell

// All visual settings live here
Singleton {
    id: root

    // ---- Style ----
    // false: macOS-like (no background, flush with the top edge, text shadow)
    // true : translucent islands (glass)
    readonly property bool islands: false

    // ---- Layout ----
    readonly property int barHeight: islands ? 38 : 32
    readonly property int outerGap: islands ? 8 : 0   // Gap between the screen edge and the bar
    readonly property int edgePadding: islands ? 0 : 10 // Side padding in the borderless style
    readonly property int islandPadding: 6   // Padding inside an island
    readonly property int spacing: 4
    readonly property int radius: 14
    readonly property int chipHeight: barHeight - islandPadding * 2 + 2

    // ---- Colors (dark glass) ----
    readonly property color surface: Qt.rgba(0.08, 0.08, 0.11, 0.58)
    readonly property color surfaceStrong: Qt.rgba(0.10, 0.10, 0.14, 0.85)
    readonly property color sheen: Qt.rgba(1, 1, 1, 0.05)
    readonly property color border: Qt.rgba(1, 1, 1, 0.09)
    readonly property color hoverColor: Qt.rgba(1, 1, 1, 0.08)
    readonly property color pressedColor: Qt.rgba(1, 1, 1, 0.14)

    readonly property color text: "#ECEAF4"
    readonly property color textDim: Qt.rgba(0.93, 0.92, 0.96, 0.55)
    readonly property color textFaint: Qt.rgba(0.93, 0.92, 0.96, 0.28)

    readonly property color accent: "#B9A8FF"
    readonly property color accentSoft: Qt.rgba(0.725, 0.66, 1.0, 0.18)
    readonly property color accentFg: "#1B1630"
    readonly property color good: "#86E1B0"
    readonly property color warn: "#FFC37A"
    readonly property color danger: "#FF7A90"

    // ---- Fonts ----
    // Can be overridden with WIDGETS_FONT_FAMILY / WIDGETS_MONO_FONT_FAMILY
    // (the Home Manager module sets these from programs.widgets.fonts)
    readonly property string fontFamily: Quickshell.env("WIDGETS_FONT_FAMILY") || "Noto Sans CJK JP"
    readonly property string monoFamily: Quickshell.env("WIDGETS_MONO_FONT_FAMILY") || "Maple Mono NF CN"
    readonly property int fontSize: 12
    readonly property int fontSizeSmall: 10
    readonly property int iconSize: 15

    // ---- Animation ----
    readonly property int animFast: 140
    readonly property int animMed: 260
    readonly property int animSlow: 420

    // ---- Features ----
    // Request blur behind the bar on compositors that support ext-background-effect-v1
    readonly property bool blur: islands

    // Drop shadow on text in the borderless style so it stays readable on bright wallpapers
    readonly property bool textShadow: !islands
    readonly property real shadowOpacity: 0.55
}

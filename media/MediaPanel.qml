import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.config
import qs.components
import qs.services

// Media panel: album art, track info, spectrum visualizer, seekable progress and controls
//
// - The blurred album art is the panel background, and its dominant color is the accent
//   (visualizer, progress, play button)
// - Pills at the bottom switch between players when there are several
// - Drawn on a transparent overlay below the bar like the other menus (see TrayMenu.qml):
//   clicking outside or pressing Esc closes it, and only one menu is open at a time (Popups)
PanelWindow {
    id: root

    required property Item anchorItem
    required property var ownerWindow    // PanelWindow of the bar that shows the panel

    readonly property var player: Players.active
    readonly property int panelWidth: 380
    readonly property int gap: 6
    readonly property int screenMargin: 8

    readonly property string artUrl: player?.trackArtUrl ?? ""

    // ---- Accent color from the album art ----
    // Most colorful of the quantized colors, lifted so it stays readable on the dark panel
    readonly property color accent: {
        const cs = quantizer.colors ?? [];
        if (!artUrl || cs.length === 0) return Theme.accent;
        let best = cs[0], score = -1;
        for (const c of cs) {
            const s = c.hsvSaturation * (0.4 + c.hsvValue);
            if (s > score) { score = s; best = c; }
        }
        return Qt.hsla(best.hslHue, Math.min(0.85, Math.max(0.45, best.hslSaturation)), Math.max(0.68, best.hslLightness), 1);
    }
    readonly property color accentInk: "#141218"   // icon color on top of the accent

    ColorQuantizer {
        id: quantizer
        source: root.artUrl
        depth: 3
        rescaleSize: 64
    }

    // ---- Open / close ----
    function open() {
        updateAnchor();
        visible = true;
        Popups.opened(root);
    }
    function close() { visible = false; }
    function toggle() { visible ? close() : open(); }

    onVisibleChanged: {
        if (visible) {
            keys.forceActiveFocus();
            Cava.acquire();
        } else {
            Cava.release();
            Popups.closed(root);
        }
    }

    // MPRIS does not push position updates; poll while the panel is open
    Timer {
        interval: 500
        repeat: true
        running: root.visible && (root.player?.isPlaying ?? false)
        onTriggered: root.player.positionChanged()
    }

    // ---- Position ----
    property real anchorCenterX: 0
    function updateAnchor() {
        const p = anchorItem.mapToItem(ownerWindow.contentItem, 0, 0);
        anchorCenterX = Theme.outerGap + p.x + anchorItem.width / 2;
    }

    // ---- Overlay layer (covers the area below the bar) ----
    screen: ownerWindow.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    color: "transparent"
    visible: false

    WlrLayershell.namespace: "widgets-media"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    BackgroundEffect.blurRegion: Region { item: panel; radius: panel.radius }

    // Close when the player goes away
    onPlayerChanged: if (!player) close()

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.close()
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            const p = root.player;
            switch (e.key) {
            case Qt.Key_Escape: root.close(); break;
            case Qt.Key_Space: if (p?.canTogglePlaying) p.togglePlaying(); break;
            case Qt.Key_Right: if (p?.canGoNext) p.next(); break;
            case Qt.Key_Left: if (p?.canGoPrevious) p.previous(); break;
            default: return;
            }
            e.accepted = true;
        }
    }

    // ---- Shadow ----
    RectangularShadow {
        anchors.fill: panel
        radius: panel.radius
        blur: 18
        offset.y: 5
        color: Qt.rgba(0, 0, 0, 0.5)
        opacity: panel.opacity
        scale: panel.scale
    }

    // ---- Panel ----
    ClippingRectangle {
        id: panel

        x: Math.round(Math.max(root.screenMargin,
                               Math.min(root.width - width - root.screenMargin,
                                        root.anchorCenterX - width / 2)))
        y: root.gap
        width: root.panelWidth
        height: column.implicitHeight + 32
        radius: 18
        color: Theme.surfaceStrong
        border.color: Theme.border
        border.width: 1

        transformOrigin: Item.Top
        opacity: root.visible ? 1 : 0
        scale: root.visible ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        Behavior on scale { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic } }

        // Blurred album art as the background, darkened for contrast
        Image {
            id: backdrop
            anchors.fill: parent
            source: root.artUrl
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(128, 128)
            asynchronous: true
            visible: false
        }
        MultiEffect {
            anchors.fill: parent
            source: backdrop
            visible: backdrop.status === Image.Ready
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            saturation: 0.15
            opacity: 0.45
        }
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.05, 0.05, 0.08, 0.55)
        }

        // Swallow clicks on the panel so they don't reach the outside-click catcher
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: column
            x: 16
            y: 16
            width: parent.width - 32
            spacing: 14

            // ---- Art + track info ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                ClippingRectangle {
                    implicitWidth: 92
                    implicitHeight: 92
                    radius: 12
                    color: Theme.hoverColor

                    Image {
                        id: art
                        anchors.fill: parent
                        source: root.artUrl
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(184, 184)
                        asynchronous: true
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.animMed } }
                    }
                    Icon {
                        anchors.centerIn: parent
                        visible: art.status !== Image.Ready
                        parts: Icons.music()
                        size: 36
                        color: Theme.textFaint
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 3

                    Text {
                        Layout.fillWidth: true
                        text: root.player?.trackTitle || "Unknown title"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize + 3
                        font.weight: Font.DemiBold
                        color: Theme.text
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Label {
                        Layout.fillWidth: true
                        text: root.player?.trackArtist ?? ""
                        visible: text.length > 0
                        color: Theme.textDim
                    }
                    Label {
                        Layout.fillWidth: true
                        text: root.player?.trackAlbum ?? ""
                        visible: text.length > 0
                        font.pixelSize: Theme.fontSizeSmall + 1
                        color: Theme.textFaint
                    }
                    // Player name
                    Label {
                        Layout.topMargin: 4
                        text: root.player?.identity ?? ""
                        visible: text.length > 0
                        font.pixelSize: Theme.fontSizeSmall
                        color: root.accent
                    }
                }
            }

            // ---- Spectrum visualizer ----
            Item {
                id: spectrum
                visible: Cava.available
                Layout.fillWidth: true
                implicitHeight: 30

                readonly property real gapWidth: 3
                readonly property real barWidth: (width - gapWidth * (Cava.bars - 1)) / Cava.bars

                Repeater {
                    model: Cava.bars
                    delegate: Rectangle {
                        required property int index
                        // Only follow the data while the panel is open: hidden items still evaluate bindings
                        // and run animations, which would cost CPU on every cava frame
                        readonly property real level: root.visible ? (Cava.values[index] ?? 0) : 0
                        x: index * (spectrum.barWidth + spectrum.gapWidth)
                        width: spectrum.barWidth
                        height: Math.max(3, level * spectrum.height)
                        anchors.bottom: parent.bottom
                        radius: Math.min(width / 2, 2)
                        color: root.accent
                        opacity: 0.35 + 0.65 * level
                        Behavior on height { enabled: root.visible; NumberAnimation { duration: 70 } }
                    }
                }
            }

            // ---- Progress ----
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                visible: (root.player?.lengthSupported ?? false) && root.player.length > 0

                Item {
                    id: progress
                    Layout.fillWidth: true
                    implicitHeight: 14

                    readonly property real ratio: {
                        const p = root.player;
                        if (!p || p.length <= 0) return 0;
                        return Math.max(0, Math.min(1, (seek.pressed ? seek.dragRatio : p.position / p.length)));
                    }
                    readonly property bool active: seek.containsMouse || seek.pressed

                    // Track
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: progress.active ? 6 : 4
                        radius: height / 2
                        color: Theme.textFaint
                        Behavior on height { NumberAnimation { duration: Theme.animFast } }

                        Rectangle {
                            width: parent.width * progress.ratio
                            height: parent.height
                            radius: parent.radius
                            color: root.accent
                        }
                    }
                    // Knob (shown while hovering / dragging)
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: progress.width * progress.ratio - width / 2
                        width: 12
                        height: 12
                        radius: 6
                        color: Theme.text
                        scale: progress.active ? 1 : 0
                        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutBack } }
                    }

                    MouseArea {
                        id: seek
                        property real dragRatio: 0
                        anchors.fill: parent
                        anchors.topMargin: -4
                        anchors.bottomMargin: -4
                        hoverEnabled: true
                        enabled: root.player?.canSeek ?? false
                        cursorShape: Qt.PointingHandCursor
                        preventStealing: true
                        onPressed: m => dragRatio = Math.max(0, Math.min(1, m.x / width))
                        onPositionChanged: m => { if (pressed) dragRatio = Math.max(0, Math.min(1, m.x / width)); }
                        onReleased: {
                            const p = root.player;
                            if (p?.canSeek) p.position = dragRatio * p.length;
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        mono: true
                        text: Players.formatTime(seek.pressed ? seek.dragRatio * (root.player?.length ?? 0) : (root.player?.position ?? 0))
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textDim
                        Layout.fillWidth: true
                    }
                    Label {
                        mono: true
                        text: Players.formatTime(root.player?.length ?? 0)
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textDim
                    }
                }
            }

            // ---- Controls ----
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 14

                ControlButton {
                    visible: root.player?.shuffleSupported ?? false
                    parts: Icons.shuffle()
                    toggled: root.player?.shuffle ?? false
                    onClicked: root.player.shuffle = !root.player.shuffle
                }
                ControlButton {
                    parts: Icons.previous()
                    iconSize: 18
                    enabled: root.player?.canGoPrevious ?? false
                    onClicked: root.player.previous()
                }

                // Play / pause
                Rectangle {
                    implicitWidth: 48
                    implicitHeight: 48
                    radius: 24
                    color: root.accent
                    scale: playMouse.pressed ? 0.92 : playMouse.containsMouse ? 1.05 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.animMed } }

                    Icon {
                        anchors.centerIn: parent
                        parts: root.player?.isPlaying ? Icons.pause() : Icons.play()
                        size: 20
                        color: root.accentInk
                    }
                    MouseArea {
                        id: playMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: root.player?.canTogglePlaying ?? false
                        onClicked: root.player.togglePlaying()
                    }
                }

                ControlButton {
                    parts: Icons.next()
                    iconSize: 18
                    enabled: root.player?.canGoNext ?? false
                    onClicked: root.player.next()
                }
                ControlButton {
                    visible: root.player?.loopSupported ?? false
                    readonly property int loop: root.player?.loopState ?? MprisLoopState.None
                    parts: loop === MprisLoopState.Track ? Icons.repeatOne() : Icons.repeat()
                    toggled: loop !== MprisLoopState.None
                    // None → Playlist → Track → None
                    onClicked: root.player.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist
                                                     : loop === MprisLoopState.Playlist ? MprisLoopState.Track
                                                     : MprisLoopState.None
                }
            }

            // ---- Player switcher (only with several players) ----
            Flow {
                visible: Players.list.length > 1
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                spacing: 6

                Repeater {
                    model: Players.list
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool current: modelData === root.player
                        implicitWidth: pillLabel.implicitWidth + 18
                        implicitHeight: 22
                        radius: 11
                        color: current ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.25)
                             : pillMouse.containsMouse ? Theme.hoverColor : "transparent"
                        border.color: current ? root.accent : Theme.border
                        border.width: 1

                        Label {
                            id: pillLabel
                            anchors.centerIn: parent
                            text: modelData.identity || "Player"
                            font.pixelSize: Theme.fontSizeSmall
                            color: parent.current ? Theme.text : Theme.textDim
                        }
                        MouseArea {
                            id: pillMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Players.select(modelData)
                        }
                    }
                }
            }
        }
    }

    // Round icon button for the secondary controls
    component ControlButton: Item {
        id: control
        property var parts: []
        property bool toggled: false
        property int iconSize: 16
        signal clicked()

        implicitWidth: 34
        implicitHeight: 34
        opacity: enabled ? 1 : 0.35

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: controlMouse.pressed ? Theme.pressedColor
                 : controlMouse.containsMouse ? Theme.hoverColor
                 : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
        }
        Icon {
            anchors.centerIn: parent
            parts: control.parts
            size: control.iconSize
            color: control.toggled ? root.accent : Theme.text
        }
        // Dot under toggled buttons (shuffle / repeat on)
        Rectangle {
            visible: control.toggled
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            width: 4
            height: 4
            radius: 2
            color: root.accent
        }
        MouseArea {
            id: controlMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: control.clicked()
        }
    }
}

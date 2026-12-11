import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config
import qs.components
import qs.services

// Battery details shown while hovering the battery chip: charge, state, charge rate / power
// draw, time until full / empty (with the clock time it happens), energy, health and cycles
Popover {
    id: root

    // Aggregated battery (what the chip shows)
    readonly property var dev: UPower.displayDevice
    // The physical battery, for health, model and the sysfs path (the display device has none)
    readonly property var bat: Array.from(UPower.devices.values)
        .find(d => d.isLaptopBattery && d !== UPower.displayDevice) ?? null

    readonly property real pct: {
        const p = dev?.percentage ?? 0;
        return p <= 1 ? p * 100 : p;
    }
    readonly property int state: dev?.state ?? UPowerDeviceState.Unknown
    readonly property bool charging: state === UPowerDeviceState.Charging
    readonly property bool full: state === UPowerDeviceState.FullyCharged
    readonly property bool discharging: state === UPowerDeviceState.Discharging
    readonly property real rate: Math.abs(dev?.changeRate ?? 0)
    readonly property real seconds: charging ? (dev?.timeToFull ?? 0)
                                   : discharging ? (dev?.timeToEmpty ?? 0) : 0

    readonly property color levelColor: charging || full ? Theme.good
                                      : pct <= 15 ? Theme.danger
                                      : pct <= 30 ? Theme.warn
                                      : Theme.text

    readonly property string stateText: charging ? "Charging"
        : full ? "Fully charged"
        : discharging ? "On battery"
        : state === UPowerDeviceState.PendingCharge ? "Plugged in, not charging"
        : UPower.onBattery ? "On battery" : "Plugged in"

    function duration(s: real): string {
        const m = Math.round(s / 60);
        if (m < 60) return `${m}m`;
        return `${Math.floor(m / 60)}h ${String(m % 60).padStart(2, "0")}m`;
    }

    // Cycle count is not exposed over D-Bus by Quickshell; read it from sysfs when opening
    readonly property string sysfsPath: {
        const p = bat?.nativePath ?? "";
        return p === "" ? "" : p.startsWith("/") ? p : `/sys/class/power_supply/${p}`;
    }
    readonly property int cycles: parseInt(cycleFile.text()) || 0
    FileView {
        id: cycleFile
        path: root.sysfsPath ? `${root.sysfsPath}/cycle_count` : ""
        printErrors: false
    }
    onOpenChanged: if (open) cycleFile.reload()

    // "1h 04m" until full / empty, and the clock time it happens
    readonly property string timeText: {
        if (full) return "";
        if (seconds <= 0) return charging || discharging ? "Estimating time…" : "";
        Time.minute;   // keep the clock time current
        const at = Qt.formatTime(new Date(Date.now() + seconds * 1000), "HH:mm");
        return charging ? `Full in ${duration(seconds)} · at ${at}`
                        : `${duration(seconds)} left · until ${at}`;
    }

    // Current full capacity / design capacity. Quickshell has no design capacity, and sysfs may
    // report charge (µAh) instead of energy, so derive it from the health
    readonly property real health: bat?.healthPercentage ?? 0
    readonly property real fullWh: bat?.energyCapacity ?? 0

    contentWidth: 264

    // ---- Header: ring, charge and energy, state with rate, time left ----
    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        Ring {
            Layout.alignment: Qt.AlignTop
            implicitWidth: 47
            implicitHeight: 47
            thickness: 4
            value: root.pct / 100
            color: root.levelColor

            Icon {
                anchors.centerIn: parent
                parts: Icons.bolt()
                size: 21
                color: root.levelColor
                visible: root.charging || root.full
            }
        }

        // The three lines together are exactly as tall as the ring (20 + 13.5 + 13.5 = 47).
        // Labels center their text vertically, so a fixed height just sets the line pitch
        ColumnLayout {
            Layout.fillWidth: true
            // Digits leave empty space above them in their line box: move up 1 px so the
            // visible text is centered on the ring
            Layout.topMargin: -2
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Label {
                    Layout.alignment: Qt.AlignBaseline   // shares a baseline with the energy
                    Layout.preferredHeight: 20
                    mono: true
                    text: `${Math.round(root.pct)}%`
                    font.pixelSize: Theme.fontSize + 8
                    font.weight: Font.Bold
                }
                Item { Layout.fillWidth: true }
                Label {
                    Layout.alignment: Qt.AlignBaseline
                    mono: true
                    visible: (root.dev?.energyCapacity ?? 0) > 0
                    text: `${(root.dev?.energy ?? 0).toFixed(1)} / ${(root.dev?.energyCapacity ?? 0).toFixed(1)} Wh`
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textFaint
                }
            }
            // State and charge rate / power draw
            Label {
                Layout.fillWidth: true
                Layout.preferredHeight: 13.5
                text: root.rate > 0 ? `${root.stateText} · ${root.rate.toFixed(1)} W` : root.stateText
                font.pixelSize: Theme.fontSizeSmall + 1
                font.weight: Font.DemiBold
                color: root.charging || root.full ? Theme.good : Theme.text
            }
            Label {
                Layout.fillWidth: true
                visible: text.length > 0
                Layout.preferredHeight: 13.5
                text: root.timeText
                font.pixelSize: Theme.fontSizeSmall + 1
                color: Theme.textDim
            }
        }
    }

    // ---- Health: percentage, capacity now / design, cycles ----
    Rectangle {
        Layout.fillWidth: true
        visible: root.bat?.healthSupported ?? false
        implicitHeight: healthRow.implicitHeight + 20
        radius: 10
        color: Theme.hoverColor

        RowLayout {
            id: healthRow
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 8

            ColumnLayout {
                spacing: 1
                Label {
                    text: "Health"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textDim
                }
                Label {
                    mono: true
                    text: `${Math.round(root.health)}%`
                    font.pixelSize: Theme.fontSize + 3
                    font.weight: Font.DemiBold
                }
            }
            Item { Layout.fillWidth: true }
            ColumnLayout {
                spacing: 1
                Label {
                    Layout.alignment: Qt.AlignRight
                    visible: root.fullWh > 0 && root.health > 0
                    mono: true
                    text: `${root.fullWh.toFixed(1)} / ${(root.fullWh / root.health * 100).toFixed(1)} Wh`
                    font.pixelSize: Theme.fontSizeSmall + 1
                    color: Theme.text
                }
                Label {
                    Layout.alignment: Qt.AlignRight
                    visible: root.cycles > 0
                    text: `${root.cycles} cycles`
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textFaint
                }
            }
        }
    }

    // ---- Footer: battery model ----
    Label {
        Layout.fillWidth: true
        visible: text.length > 0
        text: root.bat?.model ?? ""
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.textFaint
    }
}

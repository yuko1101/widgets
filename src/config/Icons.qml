pragma Singleton

import QtQuick
import Quickshell

// Hand-made icon set of SVG paths
//
// - Everything is designed on a 24x24 grid with stroke width 2 and round caps, with the shape centered on (12, 12)
// - Each function returns an array of "parts", which components/Icon.qml renders
//     { d: SVG path, fill: whether to fill (default: stroke), dim: draw faint, color: color override,
//       width: stroke width override (24-grid units) }
// - Shapes and opacity change continuously with state (charge, strength, …)
Singleton {
    id: root

    function stroke(d: string): var { return { d: d }; }
    function filled(d: string): var { return { d: d, fill: true }; }
    function dimmed(part: var, on: bool): var { part.dim = on; return part; }

    // ---- System ----

    // CPU: speedometer (270° arc open at the bottom + needle pointing up-right + hub)
    // The arc center is lowered to (12, 13.2) so the visual center between the arc's top and bottom sits at y=12
    function cpu(): var {
        return [
            stroke("M6.34 18.86A8 8 0 1 1 17.66 18.86"),
            stroke("M12 13.2 15.2 10"),
            filled("M12 11.45a1.75 1.75 0 1 1 0 3.5a1.75 1.75 0 1 1 0-3.5z"),
        ];
    }

    // Memory: chip (rounded square + 3 pins per side + rounded core)
    // Three pins on a 4-grid pitch so they don't merge even at stroke width 2
    // (exact pixel snapping depends on the output scale, so use round coordinates)
    function memory(): var {
        const pins = [8, 12, 16];
        let d = "";
        for (const p of pins)
            d += `M${p} 3.75V6M${p} 18V20.25M3.75 ${p}H6M18 ${p}H20.25`;
        return [
            stroke("M8.5 6h7a2.5 2.5 0 0 1 2.5 2.5v7a2.5 2.5 0 0 1-2.5 2.5h-7A2.5 2.5 0 0 1 6 15.5v-7A2.5 2.5 0 0 1 8.5 6z"),
            stroke(d),
            filled("M10.5 9.5h3a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1h-3a1 1 0 0 1-1-1v-3a1 1 0 0 1 1-1z"),
        ];
    }

    // ---- Volume ----
    // Speaker + two sound waves. Wave opacity follows the volume; × when muted
    function volume(v: real, muted: bool): var {
        const speaker = { d: "M11 5 6.5 9H3.5v6h3l4.5 4z", fill: true };
        if (muted || v <= 0)
            return [speaker, stroke("M15.5 9.5l5 5M20.5 9.5l-5 5")];
        return [
            speaker,
            dimmed(stroke("M15 9a4.2 4.2 0 0 1 0 6"), false),
            dimmed(stroke("M18 6a8.5 8.5 0 0 1 0 12"), v < 0.5),
        ];
    }

    // ---- Network ----
    // Three concentric arcs centered at (12, 17.5) + a dot. Arcs light up by strength
    function wifi(strength: real, connected: bool): var {
        const s = strength > 1 ? strength / 100 : strength;   // accepts either 0..1 or 0..100
        const lit = !connected ? 0 : s >= 0.67 ? 3 : s >= 0.34 ? 2 : 1;
        const parts = [
            dimmed(filled("M12 16.25a1.25 1.25 0 1 1 0 2.5a1.25 1.25 0 1 1 0-2.5z"), !connected),
            dimmed(stroke("M9.17 14.67a4 4 0 0 1 5.66 0"), lit < 1),
            dimmed(stroke("M6.34 11.84a8 8 0 0 1 11.32 0"), lit < 2),
            dimmed(stroke("M3.51 9.01a12 12 0 0 1 16.98 0"), lit < 3),
        ];
        if (!connected) parts.push(stroke("M4 4l16 16"));
        return parts;
    }

    // Wired: network diagram with one node on top and two below
    function ethernet(): var {
        return [
            stroke("M9.5 3h5a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1z"),
            stroke("M12 8v4M6 12h12M6 12v4M18 12v4"),
            stroke("M3.5 16h5a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1v-3a1 1 0 0 1 1-1z"),
            stroke("M15.5 16h5a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1v-3a1 1 0 0 1 1-1z"),
        ];
    }

    // ---- Media ----
    // A triangle's centroid looks shifted left, so place it slightly left of its bounding box to look centered
    function play(): var { return [filled("M7.5 5.5v13a.8.8 0 0 0 1.2.7l10.4-6.5a.8.8 0 0 0 0-1.4L8.7 4.8a.8.8 0 0 0-1.2.7z")]; }
    function pause(): var { return [filled("M7 5h3v14H7zM14 5h3v14h-3z")]; }

    // ---- UI (menus, etc.) ----
    function chevronRight(): var { return [stroke("M9.5 6l6 6-6 6")]; }
    function chevronLeft(): var { return [stroke("M14.5 6l-6 6 6 6")]; }
    function check(): var { return [stroke("M5.5 12.5l4.5 4.5 8.5-10")]; }
    function arrowDown(): var { return [stroke("M12 4v15.5M5.5 13l6.5 6.5 6.5-6.5")]; }
    function arrowUp(): var { return [stroke("M12 20V4.5M5.5 11l6.5-6.5 6.5 6.5")]; }

    // Bolt (charging). Bounding box x 5.5..18.5 / y 2..22, centered on (12, 12)
    function bolt(): var { return [filled("M13.5 2 5.5 13.5h6L10.5 22l8-11.5h-6z")]; }

    // Flame (CPU temperature): outer flame outline + inner flame. The inner flame stays faint while cool (level < 0.4)
    // Bounding box x 6.5..17.5 / y 3.5..20, centered roughly on (12, 12)
    function flame(level: real): var {
        return [
            stroke("M12 3.5c.5 3.5 5.5 5.8 5.5 11a5.5 5.5 0 0 1-11 0c0-2.6 1.4-4.2 2.6-5.6.3 1.6 1 2.6 2.1 3.1C10.9 9.2 11.2 6.1 12 3.5z"),
            dimmed(filled("M12 13c1.3 1.5 2.1 2.5 2.1 3.7a2.1 2.1 0 0 1-4.2 0c0-1.2.8-2.2 2.1-3.7z"), level < 0.4),
        ];
    }

    // Sun (screen brightness): center circle + dots in 8 directions. Diagonal dots dim at low brightness (level < 0.5)
    function sun(level: real): var {
        // Filled circle of radius r centered at (cx, cy)
        const dot = (cx, cy, r) => `M${cx} ${(cy - r).toFixed(2)}a${r} ${r} 0 1 1 0 ${2 * r}a${r} ${r} 0 1 1 0 ${-2 * r}z`;
        const R = 7.6, d = (R / Math.SQRT2).toFixed(2) * 1, r = 1.35;
        return [
            filled(dot(12, 12, 3.6)),
            dimmed(filled(dot(12, 12 - R, r) + dot(12, 12 + R, r) + dot(12 - R, 12, r) + dot(12 + R, 12, r)), false),
            dimmed(filled(dot(12 - d, 12 - d, r) + dot(12 + d, 12 - d, r) + dot(12 - d, 12 + d, r) + dot(12 + d, 12 + d, r)), level < 0.5),
        ];
    }

    // ---- Media controls ----
    // Previous / next: triangle + bar, centered on x = 12
    function previous(): var { return [filled("M17.5 6.6v10.8a.7.7 0 0 1-1.1.6l-7.6-5.4a.7.7 0 0 1 0-1.2l7.6-5.4a.7.7 0 0 1 1.1.6z"), stroke("M6.5 6.5v11")]; }
    function next(): var { return [filled("M6.5 6.6v10.8a.7.7 0 0 0 1.1.6l7.6-5.4a.7.7 0 0 0 0-1.2L7.6 6a.7.7 0 0 0-1.1.6z"), stroke("M17.5 6.5v11")]; }
    // Shuffle: two crossing paths with arrowheads on the right
    function shuffle(): var {
        return [
            stroke("M3.5 7h3c2 0 3 1 4.3 3.3l1.4 2.4C13.5 15 14.5 17 17 17h3"),
            stroke("M3.5 17h3c1.4 0 2.3-.6 3.1-1.7M14.4 8.7C15.2 7.6 16 7 17.5 7H20"),
            stroke("M17.5 4.5L20 7l-2.5 2.5M17.5 14.5L20 17l-2.5 2.5"),
        ];
    }
    // Repeat: loop of two arrows. repeatOne adds a "1" in the middle
    function repeat(): var {
        return [
            stroke("M4.5 11.5V10a3 3 0 0 1 3-3H19M16.5 4.5L19 7l-2.5 2.5"),
            stroke("M19.5 12.5V14a3 3 0 0 1-3 3H5M7.5 19.5L5 17l2.5-2.5"),
        ];
    }
    function repeatOne(): var {
        return repeat().concat([{ d: "M11 11l1.2-.8v4", width: 1.6 }]);
    }
    // Music note (placeholder when there is no album art)
    function music(): var {
        return [
            stroke("M9 17.5V6.5l10-2.2v11"),
            filled("M9 17.5a2.5 2.5 0 1 1-5 0a2.5 2.5 0 1 1 5 0zM19 15.3a2.5 2.5 0 1 1-5 0a2.5 2.5 0 1 1 5 0z"),
        ];
    }

    // Bell (notifications): body + clapper. Bounding box y 3.5..21, centered roughly on (12, 12)
    function bell(): var {
        return [
            stroke("M6 15V9.5a6 6 0 0 1 12 0V15l1.5 1.5h-15z"),
            stroke("M10 19a2 2 0 0 0 4 0"),
        ];
    }
    // Bell with a slash (Do Not Disturb)
    function bellOff(): var {
        return bell().concat([stroke("M4 3.5l16 17")]);
    }
    // Close (×)
    function close(): var { return [stroke("M6.5 6.5l11 11M17.5 6.5l-11 11")]; }

    // Pushpin (pinning). Head + needle. Bounding box x 7..17 / y 3..21, centered on (12, 12)
    function pin(): var {
        return [
            stroke("M9.5 3h5l-.8 5.5L17 12H7l3.3-3.5z"),
            stroke("M12 12v9"),
        ];
    }

    // Padlock (secured network): shackle + body. Bounding box x 6..18 / y 4.5..19.5
    function lock(): var {
        return [
            stroke("M8.5 11V8a3.5 3.5 0 0 1 7 0v3"),
            filled("M7.5 10.5h9A1.5 1.5 0 0 1 18 12v6a1.5 1.5 0 0 1-1.5 1.5h-9A1.5 1.5 0 0 1 6 18v-6a1.5 1.5 0 0 1 1.5-1.5z"),
        ];
    }
    // Three dots (more actions)
    function more(): var {
        return [filled("M7.2 12a1.7 1.7 0 1 1-3.4 0a1.7 1.7 0 1 1 3.4 0zM13.7 12a1.7 1.7 0 1 1-3.4 0a1.7 1.7 0 1 1 3.4 0zM20.2 12a1.7 1.7 0 1 1-3.4 0a1.7 1.7 0 1 1 3.4 0z")];
    }
    // Eye (show / hide a password)
    function eye(): var {
        return [
            stroke("M2.5 12Q12 1.5 21.5 12Q12 22.5 2.5 12z"),
            filled("M14.8 12a2.8 2.8 0 1 1-5.6 0a2.8 2.8 0 1 1 5.6 0z"),
        ];
    }
    function eyeOff(): var { return eye().concat([stroke("M4.5 19.5l15-15")]); }

    // Bluetooth rune. With a connected device: a dot on each side
    function bluetooth(connected: bool): var {
        const rune = stroke("M7 7.5l10 9L12 21V3l5 4.5l-10 9");
        return connected
            ? [rune, filled("M4.6 12a1.6 1.6 0 1 1-3.2 0a1.6 1.6 0 1 1 3.2 0zM22.6 12a1.6 1.6 0 1 1-3.2 0a1.6 1.6 0 1 1 3.2 0z")]
            : [rune];
    }
    // Device type from the icon name BlueZ reports ("audio-headset", "input-mouse", …)
    function bluetoothDevice(icon: string): var {
        if (icon === "audio-headset" || icon === "audio-headphones")
            return [
                stroke("M4 15v-2.5a8 8 0 0 1 16 0V15"),
                filled("M4.5 13.5h1.5a2 2 0 0 1 2 2v3a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2V15a1.5 1.5 0 0 1 1.5-1.5zM19.5 13.5h-1.5a2 2 0 0 0-2 2v3a2 2 0 0 0 2 2h1a2 2 0 0 0 2-2V15a1.5 1.5 0 0 0-1.5-1.5z"),
            ];
        if (icon.startsWith("audio"))   // speaker
            return [
                stroke("M8 3h8a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z"),
                stroke("M15 14.5a3 3 0 1 1-6 0a3 3 0 1 1 6 0z"),
                filled("M13.3 7.3a1.3 1.3 0 1 1-2.6 0a1.3 1.3 0 1 1 2.6 0z"),
            ];
        if (icon === "input-mouse")
            return [stroke("M12 3a6 6 0 0 1 6 6v6a6 6 0 0 1-12 0V9a6 6 0 0 1 6-6z"), stroke("M12 7.5v3")];
        if (icon === "input-keyboard")
            return [
                stroke("M4 6h16a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2z"),
                stroke("M6.5 10h.01M10.2 10h.01M13.8 10h.01M17.5 10h.01M8 14h8"),
            ];
        if (icon === "input-gaming")
            return [
                stroke("M7.5 6.5h9a5.5 5.5 0 0 1 5.5 5.5v3a2.5 2.5 0 0 1-4.6 1.4L16 14.5H8l-1.4 1.9A2.5 2.5 0 0 1 2 15v-3a5.5 5.5 0 0 1 5.5-5.5z"),
                stroke("M8 9v3M6.5 10.5h3M16 10.5h.01"),
            ];
        if (icon === "phone")
            return [stroke("M8.5 2.5h7a2 2 0 0 1 2 2v15a2 2 0 0 1-2 2h-7a2 2 0 0 1-2-2v-15a2 2 0 0 1 2-2z"), stroke("M11 18h2")];
        if (icon === "computer")
            return [stroke("M6 5h12a1.5 1.5 0 0 1 1.5 1.5V15h-15V6.5A1.5 1.5 0 0 1 6 5z"), stroke("M2.5 19h19")];
        return bluetooth(false);
    }

    // Shelf: an open tray with a box dropping in
    function shelf(): var {
        return [
            stroke("M3 13.5v4A2.5 2.5 0 0 0 5.5 20h13a2.5 2.5 0 0 0 2.5-2.5v-4"),
            stroke("M3 13.5h4.5l1.5 2.5h6l1.5-2.5H21"),
            stroke("M12 4v8M8.5 8.5L12 12l3.5-3.5"),
        ];
    }
    // Sheet of paper with a folded corner
    function file(): var {
        return [stroke("M13.5 3H7.5A2 2 0 0 0 5.5 5v14a2 2 0 0 0 2 2h9a2 2 0 0 0 2-2V8z"), stroke("M13.5 3v5h5")];
    }
    // Lines of text
    function text(): var {
        return [stroke("M5 6h14M5 10h14M5 14h14M5 18h9")];
    }
    // Two chain links
    function link(): var {
        return [
            stroke("M10.5 13.5a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1"),
            stroke("M13.5 10.5a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"),
        ];
    }
    // Two overlapping sheets
    function copy(): var {
        return [
            stroke("M10 8h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-8a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2z"),
            stroke("M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"),
        ];
    }
}

# widgets

A collection of Wayland widgets built with [Quickshell](https://quickshell.org/). For now it is just a status bar, with more widgets planned.

**Compositor-agnostic.** It does not use any compositor-specific IPC (niri, Hyprland, sway, …) and relies only on generic Wayland protocols and D-Bus services.

![Bar (default: borderless)](docs/screenshots/bar.png)

## Bar

The default style is a macOS-like borderless bar: it sits flush against the top edge of the screen, with a soft shadow behind the text. A single setting switches it to a glassy style with translucent floating "islands".

Islands style (`islands: true`):

![Islands style](docs/screenshots/bar-islands.png)

A close-up of the system area on the right: tray, CPU, RAM, network speed, Wi-Fi, volume and battery. CPU, RAM and volume show their level as a thin vertical bar next to the icon, and hovering swaps the icon for the number. Network speed shows only arrows until you hover or click it (shown expanded here). Battery shows its charge as a ring.

![Right side close-up](docs/screenshots/bar-right.png)

| Module | Source | Interaction |
|---|---|---|
| Workspaces | `ext-workspace-v1` | Click to switch, scroll for previous/next |
| Focused window | `wlr-foreign-toplevel-management` + `.desktop` entries | — |
| Clock | — | Click to toggle seconds |
| Media | MPRIS + cava | Shows a small live spectrum while playing. Click: open the media panel (album art, spectrum visualizer, seekable progress, shuffle / repeat, player switcher), middle-click: play/pause, right-click: next, scroll: previous/next |
| Tray | StatusNotifierItem | Left-click: activate, middle-click: secondary action, right-click: menu. Pinned items are always shown; the rest hide behind "‹". Drag & drop to reorder (dropping across the divider pins / unpins). Pinning is also available at the bottom of each menu |
| CPU / RAM / temperature | `/proc/stat`, `/proc/meminfo`, hwmon (coretemp, k10temp, …) | Hover to show values, click to toggle detailed labels |
| Network speed | `/proc/net/dev` (physical NICs only, to avoid double-counting VPN tunnels) | Hover to show values, click to keep them shown |
| Shelf | — | Drop files, links or text on the icon to hold them for a while (until removed or the bar restarts). Click to open the shelf: drag items out into other apps, click to open files and links or copy text |
| Network | NetworkManager | Click to open the network panel: turn Wi-Fi on / off, connect to networks in range (asks for the password when needed), disconnect or forget saved ones |
| Bluetooth | BlueZ | Hidden without an adapter. Dots beside the icon mean a device is connected. Click to open the Bluetooth panel: turn Bluetooth on / off, pair and connect devices nearby, see their battery, disconnect or forget them |
| Screen brightness | `/sys/class/backlight` | Hover to show the level |
| Volume | PipeWire | Hover to show the level, click to mute |
| Battery | UPower | Charge shown as a ring, with a bolt inside while on AC power. Hover for details: charge rate / power draw, time until full / empty (and the clock time), energy, health (capacity now / design) and cycle count |
| Notifications | `org.freedesktop.Notifications` (built-in daemon) | Toasts at the top right (critical ones stay until closed; hovering pauses them). Bell: click to open the notification center (Inbox: notifications not dismissed yet; History: the last 200 received, including dismissed ones, with actions usable while the app still has the notification open; Do Not Disturb; Clear all), right-click to toggle Do Not Disturb |

- A module hides itself when its protocol or service is unavailable — e.g. a compositor without ext-workspace, a system without NetworkManager, or a desktop without a battery.
- One bar is shown per monitor.
- The bar includes its own notification daemon. Only one daemon can own `org.freedesktop.Notifications`, so stop any other one (mako, dunst, another shell, …) to use it; until then the bell stays empty, and it takes over automatically once the name is free.
- Icons are hand-drawn SVG paths rather than Nerd Font glyphs (see [Icons](#icons)).

### Compositor support

Workspaces need `ext-workspace-v1` and the focused window needs `wlr-foreign-toplevel-management`. Both are supported by niri (25.05+), sway, Hyprland, labwc and others. The islands style requests blur through `ext-background-effect-v1`; on compositors without it the islands are simply translucent.

## Requirements

- Quickshell 0.3 or later (for `Quickshell.WindowManager` and `Quickshell.Networking`)
- Fonts (default; change them in [src/config/Theme.qml](src/config/Theme.qml), with the `WIDGETS_FONT_FAMILY` / `WIDGETS_MONO_FONT_FAMILY` environment variables, or with the Home Manager `fonts` options):
  - UI text: Noto Sans CJK JP
  - Numbers / clock: Maple Mono NF CN
- Optional services: PipeWire, NetworkManager, UPower, an MPRIS-capable player, [cava](https://github.com/karlstav/cava) (spectrum visualizer; hidden when not installed — the Nix package includes it)

## Usage

With Nix, the devShell provides Quickshell. With direnv it is enabled as soon as you `cd` into the directory.

```bash
nix develop -c quickshell -p src
```

If Quickshell is already installed, run it directly:

```bash
quickshell -p /path/to/widgets/src
```

For everyday use, symlink the `src` directory into `~/.config/quickshell/` so it can be started by name:

```bash
ln -s "$PWD/src" ~/.config/quickshell/widgets
```

```bash
quickshell -c widgets
```

Quickshell reloads automatically when you save a file while it is running.

### Home Manager

The flake provides a Home Manager module that installs the bar, its fonts and a systemd user service:

```nix
# flake.nix
inputs.widgets.url = "github:yuko1101/widgets";

# home.nix
{ inputs, ... }:
{
  imports = [ inputs.widgets.homeManagerModules.default ];

  programs.widgets = {
    enable = true;
    # systemd.target = "graphical-session.target";  # unit to start with
    # systemd.enable = false;           # don't auto-start
    # fonts.text = { name = "Inter"; package = pkgs.inter; };          # UI text font
    # fonts.mono = { name = "JetBrains Mono"; package = null; };      # null: don't install
  };
}
```

The service runs `widgets`, a wrapper that starts Quickshell with this config from the Nix store. You can also try it without installing:

```bash
nix run github:yuko1101/widgets
```

State such as tray pins is kept in `~/.local/state/quickshell/by-shell/widgets/` regardless of where the config lives (`//@ pragma ShellId widgets`), so it survives rebuilds.

## Customization

All visual settings live in [src/config/Theme.qml](src/config/Theme.qml).

| Property | Description |
|---|---|
| `islands` | `false`: borderless (macOS-like) / `true`: translucent islands with blur |
| `barHeight`, `outerGap`, `edgePadding` | Bar height and margins |
| `surface` | Island background color; the 4th component is the opacity |
| `accent`, `good`, `warn`, `danger` | Accent and status colors |
| `fontFamily`, `monoFamily` | Fonts (overridable with `WIDGETS_FONT_FAMILY` / `WIDGETS_MONO_FONT_FAMILY`) |
| `textShadow`, `shadowOpacity` | Text shadow used by the borderless style |

Module order and which modules are shown are set in [src/bar/Bar.qml](src/bar/Bar.qml).

## Icons

Icons are defined as SVG paths in [src/config/Icons.qml](src/config/Icons.qml) and rendered with `QtQuick.Shapes` by [src/components/Icon.qml](src/components/Icon.qml).

- They are drawn on a 24×24 grid with a stroke width of 2 and round caps. Each shape is centered on (12, 12), so icons never drift off-center the way font glyphs can.
- Each function returns an array of "parts":

  ```js
  { d: "M…", fill: true, dim: false, color: "#fff", width: 1.5 }
  ```

  | Key | Meaning |
  |---|---|
  | `d` | SVG path |
  | `fill` | Fill the shape (stroked when omitted) |
  | `dim` | Draw in the faint color |
  | `color` | Override the color |
  | `width` | Override the stroke width (in 24-grid units) |

- Icons change continuously with state: Wi-Fi lights up arcs by signal strength and volume fades its sound waves.

To add an icon, add a function to `Icons.qml` and use it as `Icon { parts: Icons.foo() }`.

## Directory layout

```
nix/hm-module.nix      Home Manager module (flake output homeManagerModules.default)
docs/screenshots/      Screenshots for this README
src/                   QML config (the directory Quickshell loads)
  shell.qml            Entry point (creates one Bar per monitor; fixes the ShellId)
  bar/
    Bar.qml            Layout, layer-shell setup, blur region
    modules/           Bar modules
  components/          Shared components (Island, Chip, Icon, ValueIcon, LevelBar, Ring, Toggle, ActionButton, Label, Popups, Popover, MenuPanel, NotificationCard)
  notifications/       Notification toasts and the notification center
  media/               Media panel
  network/             Network panel (Wi-Fi list)
  bluetooth/           Bluetooth panel (device list)
  shelf/               Shelf panel (items dropped on the shelf icon)
  config/
    Theme.qml          Visual settings (singleton)
    Icons.qml          SVG icon definitions (singleton)
  services/
    SysStats.qml       CPU / memory usage and CPU temperature (singleton)
    NetStats.qml       Download / upload speed (singleton)
    Brightness.qml     Screen brightness, read and set (singleton)
    TrayPins.qml       Tray pin state and order (singleton; saved to ~/.local/state/quickshell/by-shell/widgets/tray.json)
    Notifs.qml         Notification daemon, inbox, received history and Do Not Disturb (singleton; DND saved to notifications.json, history to notification-log.json)
    Players.qml        MPRIS player selection (singleton)
    Cava.qml           Spectrum data from cava, one shared process at 60 fps, running only while a visualizer is shown; the bar samples it at 30 Hz (singleton)
    Time.qml           Wall-clock time for the clock, kept correct after suspend (singleton)
```

## License

[MIT](LICENSE) © yuko1101

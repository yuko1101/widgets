# AGENTS.md

Guide for AI agents working in this repository. The human-facing overview is in [README.md](README.md).

## Project overview

- A collection of Wayland widgets built with [Quickshell](https://quickshell.org/) (QML / Qt 6). Currently only a status bar.
- The Quickshell version is pinned by the flake's devShell (currently 0.3.1).
- Code comments and documentation are written in English.

## Core principles

- **Compositor-agnostic.** Do not use compositor-specific IPC modules (`Quickshell.Hyprland`, `Quickshell.I3`, …). The author uses niri, but niri-only features are out of scope too.
  - Allowed: generic Wayland protocols (`ext-workspace-v1` → `Quickshell.WindowManager`, `wlr-foreign-toplevel` → `ToplevelManager`, `wlr-layer-shell`, `ext-background-effect-v1`) and D-Bus / system services (PipeWire, UPower, NetworkManager, MPRIS, StatusNotifierItem, `/proc`).
  - When a service or protocol is missing, set the module to `visible: false`. Never error out.
- **Keep visual values in [src/config/Theme.qml](src/config/Theme.qml).** Do not hard-code colors, sizes, fonts or animation durations in modules.
- **No Nerd Font glyphs for icons.** Draw SVG paths from [src/config/Icons.qml](src/config/Icons.qml) with [src/components/Icon.qml](src/components/Icon.qml) (see below).
- **Visual details matter, especially pixel-exact centering.** Always verify changes with a screenshot.

## Layout

```
flake.nix              devShell, `packages.widgets` (wrapper running Quickshell with the QML from the store), `homeManagerModules.default`
nix/hm-module.nix      Home Manager module (`programs.widgets`: package, systemd user service, `fonts.text` / `fonts.mono` = name + package). It wraps the package to export WIDGETS_FONT_FAMILY / WIDGETS_MONO_FONT_FAMILY, which src/config/Theme.qml reads
src/                   All QML (the Quickshell config directory; run with `quickshell -p src`)
src/shell.qml          Entry point. Creates one Bar per screen via Variants. Fixes `//@ pragma ShellId widgets`
src/bar/Bar.qml        PanelWindow (layer-shell), three Islands, blur region, shadow layer
src/bar/modules/       Modules (Workspaces, ActiveWindow, Clock, Media, ShelfButton, Tray, TrayMenu, Resources, NetSpeed, Network, BluetoothStatus, ScreenBrightness, Volume, Battery + BatteryPopover, NotificationBell)
src/notifications/     NotificationToasts (pass-through overlay window at the top right) and NotificationCenter (overlay panel like TrayMenu, with Inbox / History tabs)
src/media/             MediaPanel (overlay panel opened from the Media chip: blurred art background, accent from ColorQuantizer, cava visualizer, seek, controls, player switcher). The chip itself shows a MiniSpectrum while playing
src/network/           NetworkPanel (overlay panel opened from the Network chip; scans only while open) and WifiRow (one network: connect, password prompt, disconnect, forget)
src/bluetooth/         BluetoothPanel (overlay panel opened from the BluetoothStatus chip; scans only while open) and DeviceRow (one device: pair, connect, disconnect, forget)
src/shelf/             ShelfPanel (overlay panel opened from the ShelfButton chip; also a drop target) and ShelfRow (one item: drag out, open / copy, remove)
src/components/        Shared components: Island, Chip (hoverable button), Icon, ValueIcon (icon ⇄ value), LevelBar, Ring (circular progress), Toggle (switch), ActionButton (text button), Label, Popups (tracks the open menu), Popover (read-only hover card below a bar item; pointer passes through it), MenuPanel (base of the network and Bluetooth panels: overlay, Esc / outside click, position), NotificationCard
src/config/            Singletons: Theme, Icons
src/services/          Singletons: SysStats (CPU / memory usage, CPU temperature), NetStats (network speed), Brightness (screen brightness; writes go through logind SetBrightness), TrayPins (tray pins; saved to `Quickshell.statePath("tray.json")`), Notifs (notification daemon, inbox, received log saved to `notification-log.json`, Do Not Disturb), Players (active MPRIS player), Cava (spectrum; ref-counted with acquire() / release()), Time (wall-clock time for the clock and relative timestamps), Shelf (items dropped on the shelf: file / link references, text, image data saved to the cache dir; kept in memory only)
docs/screenshots/      Images for the README
```

Imports use Quickshell's root module `qs`, which maps to `src/` (`import qs.config`, `import qs.components`, `import qs.services`, `import qs.bar.modules`).

## Running and verifying

```bash
# Run (hot-reloads when files are saved)
nix develop -c quickshell -p src

# Check for load errors (exits after a few seconds)
timeout 6 nix develop -c quickshell -p src 2>&1 | grep -vE 'INFO|portal'
```

- Loading succeeded if `Configuration Loaded` appears with no ERROR / WARN lines. portal-related WARNs can be ignored.
- There is no test suite. **After every change, check that it loads and verify it with a screenshot.**
- The author may already be running another bar (noctalia); this bar then appears below it. Never kill an instance the user is running.

### Screenshots

grim and imagemagick are not installed system-wide; use them through `nix shell`. Keep temporary files outside the repository (in a scratch directory).

```bash
nix shell nixpkgs#grim nixpkgs#imagemagick -c sh -c '
  grim /tmp/x/full.png
  magick /tmp/x/full.png -crop 1920x44+0+36 +repage /tmp/x/bar.png                         # whole bar
  magick /tmp/x/full.png -crop 80x36+1590+40 +repage -filter point -resize 800% /tmp/x/zoom.png  # zoom
'
```

- The author's screen is 1920x1080 at **scale 1.25** (logical 1536x864). Fractional logical coordinates easily become half pixels physically (see pitfalls).
- Do not judge alignment by eye alone; measure bounding boxes with `magick ... -format "%@" info:`.
- To capture a different configuration (e.g. `islands: true`), do not edit the working tree. Copy the tracked files to a scratch directory with `git ls-files`, edit the copy, and run that — otherwise the user's running instance hot-reloads the change.

### Testing clicks and keys

Interactive features such as menus can be exercised with a virtual pointer / keyboard (verified on niri). This moves the user's mouse pointer, so keep it short.

```bash
nix shell nixpkgs#wlrctl nixpkgs#wtype nixpkgs#grim -c sh -c '
  wlrctl pointer move -4000 -4000; wlrctl pointer move 1296 46   # push to the top-left corner, then move to logical coords
  wlrctl pointer click right; sleep 0.8; grim /tmp/x/a.png
  wtype -k Down -k Down; sleep 0.5; grim /tmp/x/b.png
'
```

- Coordinates are **logical** (physical px ÷ 1.25).
- `wtype` keys go to whichever surface has keyboard focus. If focus is not where you expect, they land in the user's app, so never send keys with side effects such as `Return`.
- A test copy appears as a second bar below the user's. Interact with that one to avoid touching the user's instance.
- Stop every instance you start by its PID (`Q=$!` … `kill $Q`), and check `pgrep -af quickshell` afterwards. `cmd & sleep 6; kill %1` in a chained command left one running: it showed up as the second bar, and hovering it tested stale code instead of the test copy.
- **Use `ydotool` to test dragging.** `wlrctl` can only click (it cannot hold a button). The user has write access to `/dev/uinput`, so start `ydotoold --socket-path=<scratch>/ydo.sock &`, then `YDOTOOL_SOCKET=... ydotool click 0x40` (left down) → repeated `ydotool mousemove -x -8 -y 0` → `ydotool click 0x80` (left up). Position the pointer first with `wlrctl pointer move`.
- `src/shell.qml` fixes `//@ pragma ShellId widgets`, so a test copy shares `Quickshell.statePath()` (tray pins, …) with the user's instance. To isolate a test copy's state, change the ShellId (or point `TrayPins` at a scratch file) in the copy.


### Testing notifications

The author's other shell already owns `org.freedesktop.Notifications`, so test the daemon in a private session bus. Start quickshell *inside* it and kill it at the end: when the bus goes away, quickshell keeps running (reparented) and leaves an extra bar on screen.

```bash
dbus-run-session --config-file=/run/current-system/sw/share/dbus-1/session.conf -- sh -c '
  quickshell -p src & Q=$!; sleep 5
  notify-send -a Chat -A open=Open "Alice" "Lunch at <b>12:30</b>?"   # from nixpkgs#libnotify
  notify-send -u critical "Battery low" "5% remaining"
  sleep 2; grim /tmp/x/toasts.png
  kill $Q
'
```

- Do Not Disturb and the received log are persisted in the state dir (`by-shell/widgets/notifications.json`, `notification-log.json`). Change the ShellId in a test copy so tests do not touch the user's files, and delete the test state dir afterwards.
- `notify-send -i <name>` also sends the icon as `image://icon/<name>`; resolve theme names with `Quickshell.iconPath(name, true)` (returns `""` when missing) instead of loading the URL directly.

### Testing the media panel

- Play something with an MPRIS player, e.g. mpv with the MPRIS script: build `(builtins.getFlake "nixpkgs").legacyPackages.x86_64-linux.mpv.override { scripts = [ mpvScripts.mpris ]; }`. A test track with tags and cover art can be made with ffmpeg (`aevalsrc` tones + `-disposition:v attached_pic`).
- cava listens to the default output. If that output is muted the spectrum is flat. Do not change the user's default output or unmute it; instead create a silent null sink (`pactl load-module module-null-sink sink_name=widgets_test`), play into it (`mpv --audio-device=pipewire/widgets_test`) and, in a test copy, point cava at it with `method = pulse` + `source = widgets_test.monitor` (the `pipewire` input does not pick up a sink by name). Unload the module afterwards.
- MPRIS `position` is not pushed; `MediaPanel` calls `player.positionChanged()` on a timer while open.

### Testing the network panel

Do not connect, disconnect, forget networks or flip the Wi-Fi switch on the real system: it cuts the user's (and your own) connection. Opening the panel is fine, it only scans. For everything else, replace `wifiDevice.networks.values` in a test copy's `NetworkPanel.qml` with mock `QtObject`s that have the `WifiNetwork` properties and functions and the `connectionFailed(reason)` signal. Never log passwords, not even in mocks.

- NetworkManager keeps the profile of a first connection that failed (wrong password). `WifiRow` forgets it again unless it worked before.
- Saved networks out of range stay in `networks` with `signalStrength` 0.

### Testing the Bluetooth panel

Do not switch the adapter, pair, connect or forget devices on the real system. In a test copy, replace `Bluetooth.defaultAdapter` in `BluetoothPanel.qml` with a mock `QtObject` (`enabled`, `state`, `discovering`, `pairable`, `devices.values`) holding mock devices.

- Quickshell has no pairing agent. BlueZ then uses "just works" pairing (no PIN or passkey), and leaves the adapter non-bondable, so `BluetoothPanel.pair()` sets `pairable` while pairing and restores it afterwards.
- Failed `pair()` / `connect()` calls are only logged by Quickshell. `DeviceRow` notices them by the state going back.

### Testing drag and drop

`dragon-drop` (nixpkgs) is a small drag source (`dragon-drop FILE…`) and drop target (`dragon-drop --target --print-path --keep`). Drag with `ydotool` as described above. For text, links and image data, call `Shelf.addDrop()` in a test copy with fake drop objects (`hasUrls`, `urls`, `hasText`, `text`, `formats`, `getDataAsArrayBuffer`). Copying overwrites the user's clipboard: save it with `wl-paste -n` first and restore it with `wl-copy` afterwards.

- A chip puts its children into its layout: give a `DropArea` (or anything that should cover the chip) `parent: root`.
- While dragging out of a panel, `MenuPanel.passThrough` limits the input region to the card, so the drop reaches the app below the transparent overlay.

### Measuring CPU

Measure quickshell's CPU time over 10 s from `/proc/<pid>/stat` (fields 14 + 15, divided by `getconf CLK_TCK`), in a test copy started from a scratch directory (find its pid by `readlink /proc/<pid>/cwd`). Bisect by deleting one module line from `src/bar/Bar.qml` per run. Reference numbers (one core, scale 1.25, single monitor): empty shell 0%, idle bar ≈ 2.6%, playing with the mini spectrum at 30 Hz ≈ 12.4% (15 Hz ≈ 8.2%), cava itself 1.4–2.7%.
## Icons

- Each function in [src/config/Icons.qml](src/config/Icons.qml) returns an array of parts: `{ d, fill?, dim?, color?, width? }`
  - `d`: SVG path, `fill`: fill instead of stroke, `dim`: draw with `Theme.textFaint`, `color`: color override, `width`: stroke width override (24-grid units).
- Design rules: **24x24 grid, stroke width 2, round caps and joins, shape centered on (12, 12).**
- Express state continuously, e.g. the number of lit Wi-Fi arcs, the opacity of the volume waves.
- Always check legibility at the real display size (roughly 12–16px) with a zoomed screenshot. Thin details can use `width: 1.5` to keep gaps open.
- Do not copy paths from external icon sets (licensing). Draw them yourself.

## QML / Quickshell pitfalls (learned the hard way)

- **Property names starting with `on` do not work.** Names like `onAccent` are parsed as signal handlers and fail with `Cannot assign a value to a signal`. `hover` / `pressed` also collide with existing properties; use names like `hoverColor` / `pressedColor`.
- **Do not give a module file the same name as a singleton.** A `src/bar/modules/SysStats.qml` would win through the directory's implicit import and refer to itself instead of `qs.services.SysStats` (hence the names `Resources.qml` and `ScreenBrightness.qml`).
- **`DesktopEntries` loads asynchronously after startup.** Calling `heuristicLookup()` once at startup returns null. Reference `DesktopEntries.applications.values` inside the binding so it re-evaluates when the list updates.
- **`ext-workspace` `coordinates` is an array** (e.g. `[0, 2]`). Sort workspaces lexicographically before displaying them.
- **Beware of fractional pixels.** At scale 1.25, 10 logical px is 12.5 physical px. If a texture layer (`layer.enabled` + a `MultiEffect` shadow) is offset by half a pixel, every icon and text inside it blurs. Never offset the layer itself; put margins on child anchors, and round right-aligned widths up with `Math.ceil`.
- Convert `QList<T*>` properties with `Array.from(...)` before using `filter` / `sort`.
- `Networking.devices`, `wifiDevice.networks`, `Mpris.players`, `SystemTray.items` and similar are models; read arrays from `.values`.
- PipeWire nodes must be tracked with `PwObjectTracker { objects: [sink] }`, or `audio.volume` and friends are unavailable.
- **Do not use xdg_popup grabs (`PopupWindow.grabFocus`) for popups.** During a grab the mouse press goes to the popup (to dismiss it), so another bar button cannot reopen a menu in one click; a grabbing popup opened from that click is dismissed by the compositor immediately, and Quickshell's `visible` stays true, leaving state out of sync. Draw menus on a transparent overlay layer below the bar (all edges anchored + `ExclusionMode.Normal` + `WlrLayer.Overlay`) and catch outside clicks with the overlay's MouseArea ([src/bar/modules/TrayMenu.qml](src/bar/modules/TrayMenu.qml)).
- **`PopupAnchor.margins` shrinks the anchor rectangle**; it is not a margin that pushes the popup away.
- **Hot reload of a running instance can be partial.** After several files were rewritten in quick succession, some changes were not applied even though the log said `Configuration Loaded`. If behavior looks wrong, `touch src/shell.qml` to force a full reload before investigating.
- **ListView `add` transitions can be cut off by `displaced`.** An item pushed down while its add animation is running keeps its intermediate opacity / x. Animate those back to their final values in `displaced` as well.
- **Use `ScriptModel { values: array }` for JS-array models whose items have state** (timers, animations). A plain array model recreates every delegate when the array is reassigned.
- **Every visible change redraws the whole window.** A tiny animation in the bar (e.g. the mini spectrum at ~30 fps) costs ~8% of one core in quickshell even though cava itself uses ~1.4–2.7%. Sample on a timer rather than binding to 60 fps data, and avoid `Behavior` animations on per-frame values (they keep the window redrawing at the display refresh rate). Moving it to a separate small surface barely helped. Also, hidden items still evaluate bindings and run `Behavior` animations: guard data bindings and Behaviors with `visible` so hidden visualizers cost nothing.
- **Keep animations on polled values short.** While any animation runs, the whole bar redraws at the display refresh rate. The 420 ms LevelBar animation on CPU / RAM / temperature (updated every 2 s) was the biggest idle cost: 4.3 → 2.6% of one core after shortening it to 140 ms (measured by removing modules one at a time in test copies; see the bench approach in "Testing").
- **Do not use `SystemClock` for displayed time.** It waits for the next tick with a QTimer on the monotonic clock, which stops during suspend, so the time stays stale for up to a minute after resume. Use the `Time` service, which re-reads the wall clock every 500 ms and only changes its properties when the minute (or second) changes.
- **Wheel events can have `angleDelta.y === 0`** (sent around a scroll gesture, or for horizontal scrolling). Never write `y > 0 ? a : b`: the zero events fall into `b`. Volume and brightness used to jump up by 5% per such event. (They no longer react to scrolling at all, on purpose: do not add it back.)


## Nix packaging

- Only `src/` goes into the package's store path (`lib.fileset` in `flake.nix`). Keep every QML file under `src/`.
- Commands run by `Process` inside the QML (`sh`, `cat`, `basename`, `busctl`, `cava`, `rm`, `xdg-open`) must be in the wrapper's `runtimeInputs`, since a systemd user service may have a minimal `PATH`.
- Flakes only see files tracked by git: `git add` new Nix files before `nix build` / `nix flake check`.
- Keep `//@ pragma ShellId widgets` in `src/shell.qml`; without it the state directory follows the config path, which changes with every store rebuild.
- Check with `nix build .#widgets` and `nix flake check` (the `unknown flake output 'homeManagerModules'` warning is expected).
## Shell environment

- The agent shell is zsh. Unquoted globs such as `grep --include=*.qml` fail with `no matches found`; quote them (`--include='*.qml'`). Word splitting also differs from bash, so pass file lists through `xargs`.
- `python3` and `jq` are not installed. Use them via `nix shell nixpkgs#jq -c ...` if needed.

## Git

- Commit only when the user asks.
- Commit messages are in English with an imperative subject line.
- License: MIT (yuko1101).

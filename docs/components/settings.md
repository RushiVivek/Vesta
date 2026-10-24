# Settings

A window for everything in `settings.json`: a sidebar of pages on the left,
the chosen page on the right. Every change applies and saves at once, and a
hand edit of the file updates the page while it is open.

Opens from the gear in quick settings' bottom row, or by IPC; closes on Esc,
a click outside, or the same key again.

```sh
qs -c vesta ipc call settings toggle
qs -c vesta ipc call settings open <page>   # an unknown page opens Look
qs -c vesta ipc call settings close
```

Vesta never edits your Hyprland config, so the key is yours to add to your
own binds (SUPER+comma is free):

```
bind = SUPER, comma, exec, qs -c vesta ipc call settings toggle
```

(or the Lua equivalent in your `hl.bind` setup).

## The window

- `SettingsWindow.qml`: a layer-shell window (namespace `vesta-settings`), 760 x 520, anchored to no edge so the compositor centres it on the focused monitor. It takes keyboard focus while open, sits in a `ModeSurface { kind: "panel" }`, and uses a `HyprlandFocusGrab` for click outside. (It is not called `Window.qml`: `Window` is a QtQuick type.)
- Open state and the current page live in `services/SettingsPanel.qml`, like `QuickSettings`, so other components can open it.
- **Adding a page:** one line in `SettingsWindow.pages` (`{ id, name, icon, shown, file }`; `shown` is false when what the page needs isn't installed, which hides it from the sidebar) and a `<Name>Page.qml` next to it, listed in `qmldir`.

## Row widgets

All plain items; the page wires each signal to `Settings.<key>`.

| Widget | Properties | Signal |
|---|---|---|
| `SwitchRow` | `label`, `checked` | `toggled(on)` |
| `ChoiceRow` | `label`, `model: [{ id, name }]`, `current`, `searchable` | `picked(id)`; up to 3 options sit side by side, more open a list under the row. `searchable` adds a filter field and keeps the list to 260 px, scrolling |
| `NumberRow` | `label`, `value`, `from`, `to`, `step`, `suffix` | `edited(v)`; - and + buttons, clamped |
| `SliderRow` | `label`, `icon`, `value` (0-1), `muted` | `moved(v)`, `muteClicked`; drag, click or scroll the track; the icon mutes. Its own copy, since components can't import the quick settings slider |
| `TextRow` | `label`, `text`, `placeholder` | `committed(t)`, on Enter or losing focus |
| `TimeRow` | `label`, `time` | `committed(t)`; text that isn't a valid `HH:MM` (`schedule.minutes` is -1) is refused and the field goes back |

`Page { title }` scrolls its content; `Section { title }` is a heading.

## Look

- **Mode**: the installed modes (`Mode.set`).
- **Palette**: "Wallpaper" plus each family in `palettes/` (`<family>-dark.json` / `<family>-light.json` count once).
- **Scheme**: dark or light.
- **Lock theme**: Darwan's themes from `darwan list` plus "Darwan's own" (`""`). Hidden when `darwan` isn't installed.
- **Motion**: Speed (0.5-2, step 0.1, `motionSpeed`) and Reduce motion (`reduceMotion`). `ModeSurface` loads no choreography under Reduce motion, so surfaces appear and vanish instantly; choreographies divide their durations by `Choreography.speed`.

## Audio

Always shown. Uses the `Audio` service.

- **Output** and **Input**: Device (a choice of the PipeWire sinks / sources, by node `name`; picking one sets `Pipewire.preferredDefaultAudioSink` / `Source`, and `Audio.sink` / `source` stay PipeWire's real defaults) and a volume slider (0-100 %) with mute.
- **Apps**: every app playing, then every app recording, labelled by `application.name` (else the node description), each with its own volume and mute (`StreamRow`). Streams are only tracked while this page is shown (`Audio.trackStreams`).

## Bar

Shown only when the bar is installed.

- **Edge**: top or bottom (`barPosition`). Quick settings and the notification history follow it (top when no bar is installed); popups follow `notifPosition`, the OSD stays put.
- **Clock**: 24-hour (`clock24h`) and Show seconds (`clockSeconds`; `3:04:05 PM` in 12-hour).
- **Items**: switches for Media, Tray, Notification bell and Indicators; the hidden ones are listed in `barHidden`.

## Keyboard & touchpad

Always shown. Hyprland's own input options, read live (`services/Input.qml`, `hyprctl -j getoption`) and changed as overrides (below).

| Row | Option | Range |
|---|---|---|
| Layout | `input:kb_layout` | one layout from `/usr/share/X11/xkb/rules/evdev.lst`, with a filter field; `""` is shown as "Default (us)" |
| Repeat rate | `input:repeat_rate` | 10-80 per second, step 5 |
| Repeat delay | `input:repeat_delay` | 150-1000 ms, step 50 |
| Natural scrolling | `input:touchpad:natural_scroll` | on/off |
| Tap to click | `input:touchpad:tap_to_click` | on/off |
| Pointer speed | `input:sensitivity` | -1 to 1, step 0.1 |

"Reset to Hyprland config" forgets every `input:` override and runs `hyprctl reload`.

## Hyprland overrides

Some pages (Keyboard & touchpad; Displays to come) show and change what Hyprland's config sets. **Vesta never edits `~/.config/hypr`**: a change is applied live with `hyprctl eval` and saved in `settings.json` under `hyprOverrides`, as `{ "input:touchpad:natural_scroll": { "value": false, "base": true } }`: what you chose, and what Hyprland had before (your config's value). Going back to the base value forgets the override.

**The last change wins, from either side, per setting.** At startup, after every Hyprland `configreloaded` and when a monitor is connected, each override is checked against the live value:

- live = base: your config hasn't changed, so the override is applied again (a reload had reset it);
- live = the chosen value: already in effect, nothing to do;
- anything else: you edited your config, so the override is dropped and the page shows your config's value.

A value Hyprland's reply doesn't let Vesta read is left alone (logged once). Monitor overrides (keyed `monitor:<description>`) compare mode, scale and on/off only, are only re-applied (never dropped) when the monitor is plugged in, and stay saved while it's disconnected.

A hand edit of `hyprOverrides` applies live: a new or changed entry is applied (a changed one even though Hyprland holds the old chosen value), a removed one reloads the config. Keys that aren't plain option names are dropped. The rules are `core/lib/overrides.js` (unit-tested); the check and the command queue are `core/Hypr.qml` (`docs/core.md`).

Each page that has overrides has a **Reset to Hyprland config** link: it forgets that page's overrides and reloads the config.

## Night light

Always in the sidebar; without hyprsunset its body is just "Install hyprsunset".

- **Night light** switch (`nightLight`, the same as the quick settings tile) and **Temperature** (2500-6500 K, step 100, `nightLightTemp`); a new temperature while on restarts hyprsunset with it.
- **Schedule** (`nightLightSchedule`, `nightLightFrom`, `nightLightTo`): night light goes on at From and off at To; a manual toggle holds until the next of those. Turning the schedule on sets it for the current time at once.

## Notifications

Shown only when the notifications component is installed.

- **Popups**: Position (`notifPosition`: top center, top/bottom left/right) and Default timeout (1-30 s, `notifTimeout`; used when an app sets none).
- **Do not disturb**: a Schedule switch with From and To times (`dndSchedule`, `dndFrom`, `dndTo`). `Notifs.dnd` goes on at From and off at To; a manual toggle holds until the next of those. Turning the schedule on sets it for the current time at once. "While a window is fullscreen" (`dndFullscreen`) holds popups back while the focused monitor has a fullscreen window.
- **Muted apps** (`mutedApps`): a switch for each app seen in the history. Muted notifications skip the popup but still reach history and count as unread.

## Power

Always shown; the idle and battery sections need the idle component, and the battery one a battery.

- **When idle**: minutes (0-120, 0 = never) for locking plugged in, locking / screens off / sleeping on battery, the sleep action (suspend or hibernate) and the lid action.
- **Smart stay-awake**: `smartCaffeineFullscreen` and `smartCaffeineMedia`.
- **Battery**: power saver below, low and critical percents (0-100, 0 = never) and the critical action (hibernate, suspend or none).
- **Commands**: `suspendCommand` and `hibernateCommand`, run through `sh -c` for every sleep (after the lock). Empty or "Reset to default" gives `systemctl suspend` / `systemctl hibernate`.

## Dependencies

Listed in `deps`: quickshell, hyprland, darwan, xkeyboard-config, pipewire, hyprsunset (for the pages to come).

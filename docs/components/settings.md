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
own binds (SUPER+Shift+comma here; SUPER+comma opens quick settings):

```lua
hl.bind("SUPER + SHIFT + comma", hl.dsp.exec_cmd("qs -c vesta ipc call settings toggle"))
```

**From the keyboard**, everything but the two drag editors (bar layout,
monitor arrangement) works without a mouse:

| Key | Does |
|---|---|
| Tab / Shift+Tab | Next / previous: the sidebar, then each control on the page (wraps). The page scrolls to keep it in sight; an accent ring marks it |
| ↑ ↓ (sidebar) | Open the page above / below. Wallpaper waits for Enter, since it closes the window |
| Space / Enter | Flip a switch, press a link or a weather result, open a list |
| ← → | Pick the next option side by side, nudge a number, move a volume 5 % |
| M (volume) | Mute |
| ↑ ↓ Enter (open list) | Move through it, pick. Typing goes to its filter, if it has one |
| Esc | Close an open list, stop typing in a field, else close the window (revert a display change while one waits) |

The sidebar lists the pages in the order below. A page whose component isn't installed is left out (Bar without the bar, Notifications without notifications, Power without both idle and power), so a partial install shows only what it has.

## The window

- `SettingsWindow.qml`: a layer-shell window (namespace `vesta-settings`), covering the screen and click-through outside the 760 x 520 panel, which is centred in the space Hyprland leaves free (bars, a docked phone). It takes keyboard focus while open, sits in a `ModeSurface { kind: "window" }`, and uses a `HyprlandFocusGrab` for click outside. While a display change waits for Keep, Esc reverts it instead of closing, and the grab is off (the overlay holding the keyboard would otherwise close the window). (It is not called `Window.qml`: `Window` is a QtQuick type.)
- When the control holding the keyboard goes away (its page changed, a weather result was picked, an app removed), the window takes the keyboard back so Esc and Tab keep working. Each row takes Tab itself (`activeFocusOnTab`) and draws a `FocusRing` while it has it; arrow steps come from `services/lib/keynav.js` (unit-tested).
- Open state and the current page live in `services/SettingsPanel.qml`, like `QuickSettings`, so other components can open it.
- **Adding a page:** one line in `PAGES` in `services/lib/settingspages.js` (`{ id, name, icon, file, needs }`; `needs` lists the components that read it, any one enough, `[]` = always; the launcher offers "Open <name> settings" from the same list) and a `<Name>Page.qml` next to `SettingsWindow.qml`, listed in `qmldir`.

The sidebar's last entry, **Wallpaper**, is not a page: shown when the `wallpaper` component is installed, it closes this window and opens the picker on its settings view (`SettingsPanel.close(); WallpaperPanel.show("settings")`). The current page doesn't change.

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

`Page { title }` scrolls its content, and to the control with the keyboard; `Section { title }` is a heading; `Link { text }` is an underlined action (`clicked`), e.g. "Reset to default".

## Look

- **Mode**: the installed modes by display name (`Mode.set`).
- **Palette**: "Wallpaper" plus each family in `palettes/` (`<family>-dark.json` / `<family>-light.json` count once).
- **Scheme**: dark or light.
- **Lock theme**: Darwan's themes from `darwan list` plus "Darwan's own" (`""`). Hidden when `darwan` isn't installed.
- Palette, Scheme and Lock theme only change Normal, so they're shown only while Normal is on.
- **Cursor in <mode>**: the cursor theme for the mode that is on (`modeCursors`, `{ mode: theme }`), from the themes installed in `~/.local/share/icons`, `~/.icons` and `/usr/share/icons`. The first choice is the mode's own (in Normal, yours). Applies at once, for Hyprland and GTK. A Windows cursor pack (`.ani`/`.cur` with an `install.inf` or `.crs`) becomes a theme with `scripts/import-cursors.py PACK.zip [--name NAME]` (needs `uv`; with `hyprcursor-util` the theme also scales to any cursor size in Hyprland, otherwise it only has the pack's own sizes).
- **Cursor size**: 16-96 px, step 4 (`cursorSize`). Starts at Hyprland's own size (`HYPRCURSOR_SIZE`/`XCURSOR_SIZE` from its config); choosing that size again clears the setting. Applies to every mode's cursor (`ModeLook`).
- **Window frame**: only in a mode with window frames (`ModeDef.windowFrames`, e.g. Spider-Man): one of its frames or None (`modeFrames`, `{ mode: id }`; missing = the mode's first, `"none"` = off). Applies at once to every open window. Needs the imgborders Hyprland plugin; see the mode's guide.
- **Figure** (only when the active mode's `figures` folder has built figures, e.g. Spider-Man's): **Set** (`switchFigure`), **Skin** (`switchSkin`, shown when the set has more than one), **Size** 1×/1.5×/2× (`switchSize`) and **Shows up on panels** 0–100 % (`figureChance`, 0..1: how often he plays when a panel opens; urgent notifications always). A set or skin that isn't built falls back to the first (`pickFigure` in `core/lib/sprites.js`). Changes apply to the next animation.
- **Motion**: Speed (0.5-2, step 0.1, `motionSpeed`) and Reduce motion (`reduceMotion`). `ModeSurface` loads no choreography under Reduce motion, so surfaces appear and vanish instantly; choreographies divide their durations by `Choreography.speed`.
- **Sounds** (only when the active mode has sounds, `ModeDef.sounds`, e.g. Spider-Man's thwip): **Mode sounds** on/off (`modeSounds`, default on) and **Volume** 0–100 % (`modeSoundVolume`, 0..1, default 0.5; disabled while sounds are off). `core/Sounds.qml` reads both when a sound plays.

## Bar

Shown only when the bar is installed.

- **Edge**: top or bottom (`barPosition`). Quick settings and the notification history follow it (top when no bar is installed); popups follow `notifPosition`, the OSD stays put.
- **Clock**: 24-hour (`clock24h`) and Show seconds (`clockSeconds`; `3:04:05 PM` in 12-hour).
- **Layout**: boxes for Left, Center and Right, and an Unused tray. Drag an item (Workspaces, Clock, Media, Tray, Notifications bell, Status icons) into a box to place it, up or down within a box to reorder it (top to bottom is left to right on the bar), or into Unused to take it off the bar. Saved as `barLayout` (`{ left, center, right }`, lists of item names). Until it's first saved the bar is the default one, minus anything the older `barHidden` list hid.

## Overview

Shown when the overview or hotcorners component is installed; each section only with its own component.

- **Grid** (overview): Auto or Fixed (`overviewGridMode`); Fixed adds Columns 1-6 and Rows 1-4 (`overviewGridCols`, `overviewGridRows`). The views follow at once.
- **Alt+Tab** (overview): starts with All workspaces or This workspace (`altTabScope`).
- **Hot corners** (hotcorners): per corner an action (Nothing, Focus view, Grid view, Special workspace, App, Command; Focus and Grid only with the overview installed) and, for the last three, a text field for the workspace name, desktop entry or command. Saved as `hotCorners` (`{ corner: { action, arg } }`, always the whole object). Changing a corner's action clears its text (re-picking the same action keeps it). An action that needs an argument is held on the page until one is typed, since it reads back as Nothing while empty; clearing the field later switches the corner off. Without the overview, a default Focus view shows as "Focus view (needs overview)".
- Values shown go through the components' own normalising, so a hand-edited bad value shows the defaults.

## Special workspaces

Shown when the specials component is installed. **Background apps**: per app a Name, Command and Window class (with a picker of the classes of open windows to fill it from), a Remove link, and an Add app link at the end. Saved as `specialApps` (`[{ name, command, class }]`, always the whole list). Each field saves on Enter or leaving it. An app that doesn't check out (bad or taken name, empty command or class, a class another app already has) shows why under it; until fixed its last saved version stays in use, and a new one isn't saved at all. Two apps clashing on a name or class are both held, so renaming one onto another never loses either.

## Notifications

Shown only when the notifications component is installed.

- **Popups**: Position (`notifPosition`: top center, top/bottom left/right) and Default timeout (1-30 s, `notifTimeout`; used when an app sets none).
- **Do not disturb**: a Schedule switch with From and To times (`dndSchedule`, `dndFrom`, `dndTo`). `Notifs.dnd` goes on at From and off at To; a manual toggle holds until the next of those. Turning the schedule on sets it for the current time at once, and so does a shell start; checked as for night light (below). "While a window is fullscreen" (`dndFullscreen`) holds popups back while the focused monitor has a fullscreen window.
- **Muted apps** (`mutedApps`): a switch for each app seen in the history. Muted notifications skip the popup but still reach history and count as unread.

## Displays

Always shown. Uses the `Displays` service (`services/Displays.qml`), which reads `hyprctl monitors all -j` through Hypr's queue (after every override check, on `monitoradded` / `monitorremoved` / `configreloaded`, and again a second later, since Hyprland applies a monitor change a moment after the eval returns).

- **Arrangement** (`Arrangement.qml`): the monitors that are on, as rectangles scaled to fit, sized in logical pixels (the mode divided by the scale). Drag one and let go: it snaps to the nearest spot touching another monitor's edge (sharing part of it, overlapping none, lining up with its top/bottom or left/right end within about 10 px on screen), and that position is tried. With one monitor there is nothing to drag. The snapping is `services/lib/displays.js` (unit-tested).
- **A card per monitor**: its connector name and description, **Mode** (from the monitor's `availableModes`, normalised to `1920x1080@144.00` like the live state), **Scale** (100, 125, 150, 175, 200 %, plus the live value if Hyprland settled on another) and **On**. The last monitor that's on can't be turned off: the switch says so and `Displays` refuses it too. A monitor turned on goes right of the others.

**"Keep these settings?"** Every display change is tried at once (`hyprctl eval`, not saved) and a 15 s countdown appears on every monitor (`ConfirmDisplays.qml`: one full-screen overlay per screen, namespace `vesta-confirm`; the one on the focused monitor takes the keyboard). **Keep** (or Enter) saves it as the monitor's override and applies it again, so what's saved is what's on screen even if a config reload or a monitor being plugged in undid the preview; it saves what Hyprland actually holds when that is the change (it may round a scale), else the value asked for. Keeping a monitor off is turned into a revert if no other monitor is on by then (one was unplugged during the countdown), or if the monitors can't be read. **Revert**, Esc (in the overlay or the Settings window) or the countdown running out evals the state from before the change, read just before it was applied; nothing is saved. A second change while one is waiting is refused (the overlay covers the screens anyway), and so is any change while the previous one is still landing. While a change is on trial, `Hypr.holdMonitor` keeps the override checks off that monitor (until Keep or Revert has landed) and writes the old state to `~/.cache/vesta/display-pending.json`: if the shell stops mid-countdown, the next start puts the old state back before its first check, which leaves that monitor alone.

"Reset to Hyprland config" forgets every `monitor:` override and runs `hyprctl reload`.

**Position only counts for so much.** A monitor's override holds its mode, position, scale and on/off together, but the check compares only mode, scale and on/off with your config (your config may place monitors with `position = "auto"`, so the live position says nothing about whether it changed). So if you change only a monitor's **position** in your hypr config, the Settings arrangement keeps winning until you use "Reset to Hyprland config" on this page.

## Audio

Always shown. Uses the `Audio` service.

- **Output** and **Input**: Device (a choice of the PipeWire sinks / sources, by node `name`; picking one sets `Pipewire.preferredDefaultAudioSink` / `Source`, and `Audio.sink` / `source` stay PipeWire's real defaults) and a volume slider (0-100 %) with mute.
- **Apps**: every app playing, then every app recording, labelled by `application.name` (else the node description), each with its own volume and mute (`StreamRow`). Streams are only tracked while this page is shown (`Audio.trackStreams`).

## Power

Shown when the idle or power component is installed. When idle, Smart stay-awake and Battery only appear with idle (Battery also needs a battery); Power screen and the last three commands only with power.

- **When idle**: minutes (0-120, 0 = never) for locking plugged in, locking / screens off / sleeping on battery, the sleep action (suspend or hibernate) and the lid action.
- **Smart stay-awake**: `smartCaffeineFullscreen` and `smartCaffeineMedia`.
- **Battery**: power saver below, low and critical percents (0-100, 0 = never) and the critical action (hibernate, suspend or none).
- **Commands**: `suspendCommand` and `hibernateCommand`, run through `sh -c` for every sleep (after the lock). Empty or "Reset to default" gives `systemctl suspend` / `systemctl hibernate`. Then `shutdownCommand`, `rebootCommand` and `logoutCommand` for the power screen; empty (the default) uses hyprshutdown (see [power](power.md)).
- **Power screen**: `powerHold`, seconds an option is held before it runs (0.2-5, default 1).

## Night light

Always in the sidebar; without hyprsunset its body is just "Install hyprsunset".

- **Night light** switch (`nightLight`, the same as the quick settings tile) and **Temperature** (2500-6500 K, step 100, `nightLightTemp`); a new temperature while on restarts hyprsunset with it.
- **Schedule** (`nightLightSchedule`, `nightLightFrom`, `nightLightTo`): night light goes on at From and off at To; a manual toggle holds until the next of those. Turning the schedule on sets it for the current time at once, and so does a shell start (a restart inside the window turns night light back on even if you had turned it off).

Both schedules (this one and do-not-disturb's) look at the wall clock every 30 s while they're on and act only when the window flips (`schedule.poll`, unit-tested), so a boundary passed while the laptop slept, a clock change or DST is caught within 30 s of waking. Nothing is applied until `settings.json` has loaded. `NightLight` is started by the settings and quick settings components (whichever is installed), so a saved night light and its schedule apply from startup.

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

Some pages (Displays, Keyboard & touchpad) show and change what Hyprland's config sets. **Vesta never edits `~/.config/hypr`**: a change is applied live with `hyprctl eval` and saved in `settings.json` under `hyprOverrides`, as `{ "input:touchpad:natural_scroll": { "value": false, "base": true } }`: what you chose, and what Hyprland had before (your config's value). Going back to the base value forgets the override.

**The last change wins, from either side, per setting.** At startup, after every Hyprland `configreloaded` and when a monitor is connected, each override is checked against the live value:

- live = base: your config hasn't changed, so the override is applied again (a reload had reset it);
- live = the chosen value: already in effect, nothing to do;
- anything else: you edited your config, so the override is dropped and the page shows your config's value.

A value Hyprland's reply doesn't let Vesta read is left alone (logged once). Monitor overrides (keyed `monitor:<description>`, the value `{ mode, position, scale, enabled }`) compare mode, scale and on/off only (see Displays for what that means for position), and stay saved while the monitor is disconnected. When any monitor is plugged in, every monitor override is checked and only re-applied, never dropped (so e.g. a laptop screen kept on while undocked goes off again on re-docking). A monitor value that isn't an object with a boolean `enabled` (and, when on, a string `mode` and `position` and a number `scale`; `overrides.validMonitorValue`) is dropped, never applied: only `enabled: false` turns a monitor off. An override that turns a monitor off is never re-applied when no other monitor is on (`overrides.wouldBlackout`, counting the monitors the same check has just turned off): it stays saved, with one log line, so e.g. a laptop screen turned off while docked comes back on when it starts undocked.

A hand edit of `hyprOverrides` applies live: a new or changed entry is applied (a changed one even though Hyprland holds the old chosen value), a removed one reloads the config. Keys that aren't plain option names, and option values that aren't a string, number or boolean, are dropped. The rules are `core/lib/overrides.js` (unit-tested); the check and the command queue are `core/Hypr.qml` (`docs/core.md`).

Each page that has overrides has a **Reset to Hyprland config** link: it forgets that page's overrides and reloads the config.

## Dependencies

Listed in `deps`: quickshell, hyprland, darwan, xkeyboard-config, pipewire, hyprsunset.

## Non-goals

- Wi-Fi, Bluetooth and the power profile (quick settings has them); keybind editing, default apps, locale/date/time, wallpaper, autostart; a sunset/sunrise night-light schedule (needs a location); charge limits.

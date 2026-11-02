# Quick settings

A panel at the right, next to the bar's edge (top or bottom; top when no bar is installed), with the everyday switches. Opens from
the bar's network, Bluetooth, volume or battery indicator, or `qs -c vesta ipc call quicksettings
toggle` (bound to SUPER+S); closes on Esc, a click outside, or the same key or
click again.

IPC (target `quicksettings`): `toggle`, `open`, `close`.

## What's in it

| Part | Shows | Does |
|---|---|---|
| `Tiles` | Wi-Fi, Bluetooth, Do not disturb, Caffeine, Power profile, Night light | click toggles; `›` on Wi-Fi/Bluetooth opens its list. Tiles for things the machine lacks (no adapter, no `hyprsunset`, notifications not installed) are left out |
| `Slider` ×2 | volume, brightness (brightness only with a backlight) | drag or click to set, scroll ±5 %; volume's icon mutes |
| `StatsRow` | CPU %, memory used, CPU temperature | read every 2 s, only while the main page is open; with `sysmon` installed, a click closes quick settings and opens the system monitor |
| `BottomRow` | battery % and time left (only with a battery); a power button and a gear at the right when the `power` / `settings` components are installed | each closes quick settings; the power button opens the power screen, the gear opens Settings |
| `WifiList` | networks: connected, saved, then the rest by signal | click to join; a new secured one asks for its password inline; "Forget" on saved ones. Scans only while open |
| `BluetoothList` | devices: connected, paired, nearby | click to connect / disconnect / pair; "Forget" on paired ones. Discovers only while open. A device that won't pair (it wants a PIN or a code to confirm) offers **pair in bluetuith**, which opens `kitty -e bluetuith` |

- **Caffeine** keeps the computer from idling into lock, screen-off or sleep, through an idle inhibitor on a 1×1 invisible window (`CaffeineInhibitor.qml`; an inhibitor needs a window on screen). It always starts off. With the `idle` component installed, its `›` opens **Stay awake** (`StayAwakePage.qml`): Caffeine, **Lid stays awake** (closing the lid locks but doesn't sleep; also starts off, and the tile says so while it's on), and the two smart-caffeine settings.
- **Night light** runs `hyprsunset -t <nightLightTemp>` (4500 by default) while on; a new temperature restarts it. On/off is the `nightLight` setting, so it comes back after a restart. With `nightLightSchedule` on, it goes on at `nightLightFrom` and off at `nightLightTo` (like the do-not-disturb schedule); a manual toggle holds until the next of those. The schedule is checked every 30 s, so it catches up after a suspend (`docs/components/settings.md`).
- **Power profile** cycles power saver → balanced → performance (power-profiles-daemon; performance only where offered).

Files: `Main.qml` (panel, inhibitor, IPC), `Panel.qml` (window, focus grab, page switching), `MainPage.qml`, `ListPage.qml` (back row + scrolling body), the parts above, and their rows (`Tile`, `WifiRow`, `BluetoothRow`).

## Services used

`QuickSettings` (open state, page), `Network`, `Bluetooth`, `PowerProfile`, `Caffeine`, `NightLight`, `SysStats`, `Audio`, `Brightness`, `Battery`, `Notifs` (only if notifications are installed), all in `services/`; `Theme` for every colour and font. Sorting and parsing live in `services/lib/devices.js` and `services/lib/sysstats.js`, unit-tested in `tests/`.

## How a mode hooks in

- **Colours and fonts** come from `Theme`.
- **Motion:** the panel sits in one `ModeSurface { kind: "panel" }`, so the mode's `panel` choreography decides how it appears (Spider-Man: hanging from a web). A mode that wants a different panel *layout* will bring its own parts.

## Dependencies

Listed in `deps` (pacman names): Quickshell, NetworkManager, BlueZ (+ utils), power-profiles-daemon, hyprsunset, bluetuith, brightnessctl, PipeWire, kitty.

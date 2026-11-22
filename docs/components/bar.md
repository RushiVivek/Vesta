# Bar

A bar across the top (or bottom, see Settings) of every monitor. Quick settings and the notification history open from the same edge.

| Part | Shows | Does |
|---|---|---|
| `VestaButton` | Vesta's icon (a V holding a flame, also `docs/vesta.svg`), or the mode's own (`style.vestaIcon`: Spider-Man's face on a red disc in Spider-Man mode); accent-coloured with wallpaper colours or a mode's colours, flame orange with a fixed palette; only when the launcher is installed | click to open the app grid (the grid covers the bar; Esc or a click closes it) |
| `WorkspacePills` | this monitor's workspaces; the active one is a wide accent pill, ones with windows are brighter | click to go there |
| `Clock` | `HH:mm`, or `h:mm AP`; `:ss` added with seconds (it only ticks every second while they show) | |
| `MediaChip` | what's playing (title — artist), hidden when nothing is | click to play/pause |
| `Tray` | app tray icons | left click opens the app, right click its menu (`TrayMenu`: drawn by Vesta in the mode's style, flush with the bar, over any panel including the system monitor; a submenu replaces the list, with a Back row) |
| `Bell` | notifications; a dot for unread, crossed out during do-not-disturb; only when the notifications component is installed | click to open the history |
| `Indicators` | network, Bluetooth (while it's on; accent with a device connected), volume, battery (battery hidden on machines without one) | click opens quick settings (only when installed; without it, a left click on volume mutes); right click on volume mutes; scroll on volume ±5 % |

Settings (`Settings.barPosition`, `clock24h`, `clockSeconds`, `barLayout`) pick the edge, the clock format and which items sit left, center and right, in order (`vesta`, `workspaces`, `clock`, `media`, `tray`, `bell`, `indicators`; an item in no list isn't shown). The rules are in `services/lib/barlayout.js`.

Files: `Main.qml` makes one `Bar` per monitor (monitors plugged in later get one too). `Label` and `Glyph` are the bar's text and icon styles. Icons for levels come from `services/lib/icons.js` (shared with the OSD, unit-tested in `tests/tst_icons.qml`).

## Services used

`Workspaces`, `Media`, `Audio`, `Network`, `Bluetooth`, `Battery`, `QuickSettings` (open state only), `LauncherPanel` (Vesta icon), `Notifs` (only if notifications are installed; see `Bell.qml` for why) (all in `services/`), `SystemTray` (Quickshell), and `Theme` for every colour and font.

## How a mode hooks in

- **Colours and fonts** come from `Theme`, so a mode's `colors` restyle the bar with no bar changes.
- **Motion:** the whole bar, background included, sits in one `ModeSurface { kind: "bar" }`, so the mode's `bar` choreography decides how it appears. Normal fades it in.
- A mode that wants a different bar *layout* (e.g. Iron Man's HUD) will need its own parts; that comes with that mode.

## Dependencies

Listed in `deps` (pacman names): Quickshell, UPower, NetworkManager, PipeWire, BlueZ, Inter, and the FantasqueSansM Nerd Font for icons.

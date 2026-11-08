| Background app | Show <name>, one per background app: shows its special workspace, starting the app first if needed (see [specials](specials.md)) | `specials` installed |
# Launcher

Two forms of one launcher, both on the focused monitor, sharing one "last used" record and one typed text.

## Spotlight

A search bar a quarter of the way down the screen. Nothing shows until you type; then one list:

| Kind | Rows | Shown when |
|---|---|---|
| App | every app (Quickshell's `DesktopEntries.applications`: no Hidden / NoDisplay entries) | always |
| Action | each app's desktop-file actions, "Zen Browser: New Private Window" | the app has them |
| Vesta | Open overview, Open overview grid, Open power screen, Open system monitor, Open wallpaper picker, Open quick settings, Open Settings, Switch to <mode> mode | that component (or mode) is installed |
| Toggle | Toggle Wi-Fi / Bluetooth / Do not disturb / Caffeine / Night light, Next power profile; flips in place, opens nothing; shows On/Off | the same rules quick settings uses (Wi-Fi device, Bluetooth adapter, notifications installed, quick settings installed, hyprsunset) |
| Settings | Open <page> settings, one per Settings page | Settings installed; only pages Settings shows |
| Web | Search Google for '<text>' (`xdg-open`) | something typed; always second to last |
| Terminal | Run '<text>' in terminal; the terminal stays at a shell afterwards | something typed; always last |

Up to 8 matches, then the two fixed rows. ↑/↓ pick, Enter or a click runs, Esc or a click outside closes, Tab switches to the grid.

**Ranking:** how well the text matches (name starts with it 400, a word of the name does 300, the name contains it 200, the generic name or keywords have it 100, its letters appear in order 50) plus a bonus for rows in the record, in proportion to their place in its order (most opened, then most recently opened): the first +250, then down in equal steps to 250 / n for the last of n, unused rows nothing. So a much-used app can beat an unused one that matches better. Ties: the place in that order, then App, Toggle, Vesta, Settings, Action, Background app, then A-Z.

## Grid

Full screen over a dimmed desktop: every app as an icon, most opened first (then most recently opened), never-used ones after A-Z. Apps only, also when typing (typing filters, with the spotlight's ranking). Arrows move, Enter or a click launches, right-click shows the app's actions, Esc or a click on the dim closes, Tab switches to the spotlight.

## Last used

`~/.local/state/vesta/launcher-history.json`: `{ "<row id>": { "count": <times opened>, "last": <ms timestamp> } }` (an older plain timestamp counts as opened once), ids `app:<desktop entry id>`, `cmd:<name>`, `toggle:<name>`, `page:<settings page id>`, `special:<background app name>`. Launching an app or one of its actions adds one open to the app; running a command, toggle or page adds one to that row. Web search and run in terminal aren't recorded. Only what the launcher runs counts, not apps started elsewhere. A fresh record is empty (alphabetical until you've launched things); junk in the file is ignored entry by entry. Hand edits apply live.

## Launching

Apps start detached (restarting Vesta doesn't close them) and as new copies (Enter doesn't focus a running one). Apps with `Terminal=true` (Yazi, btop) and run in terminal open in `xdg-terminal-exec` when installed, else `$TERMINAL`, else `kitty` (`-e`).

`VESTA_LAUNCH_COMMAND`: when set, every launch runs it (through `sh -c`, with the command line appended) instead, so tests start nothing.

## Opening

```sh
qs -c vesta ipc call launcher spotlight   # toggles; from the grid, switches
qs -c vesta ipc call launcher grid
qs -c vesta ipc call launcher close
```

In your Hyprland binds (e.g. `~/.config/hypr/binds/applications.lua`):

```lua
hl.bind("SUPER + space", hl.dsp.exec_cmd("qs -c vesta ipc call launcher spotlight"))
hl.bind("SUPER + Return", hl.dsp.exec_cmd("qs -c vesta ipc call launcher grid"))
```

Moving off vicinae: remove its `SUPER + space` line from `~/.config/hypr/binds/applications.lua` and `hl.exec_cmd("vicinae server")` from `~/.config/hypr/autostart/user.lua`.

## How it's built

- One full-screen layer window (`LauncherWindow`, namespace `vesta-launcher`, overlay, exclusive keyboard while open) draws both forms (`Spotlight`, `AppGrid`, choreography kinds `spotlight` and `appgrid`), so Tab never swaps windows.
- Hyprland hands the keyboard back to the window underneath when another layer surface goes away while one holds it. So opening the launcher closes the other Vesta panels and, if one was on screen, shows itself 320 ms later, once it's gone; and a row that opens a panel (Settings, the power screen…) runs once the launcher has gone (`LauncherPanel.closeThen`).
- `AppList` makes the app and action rows at startup (Quickshell only reads the desktop files once something asks). `Catalog` makes the Vesta, background-app, toggle and Settings rows. The Settings page list is shared with Settings in `services/lib/settingspages.js`.
- Matching, ordering, the record and the command lines are in `services/lib/launcher.js`, tested by `tests/tst_launcher.qml`.

## Install

`./install.sh --components launcher`. Needs `xdg-utils` (web search) and a terminal (`kitty` by default) for terminal apps.

# Launcher — design

*Date: 2026-11-02. Vesta stage 1. Replaces vicinae (today on SUPER+Space,
started by `vicinae server` in the user's autostart). User-decided unless
marked "Claude's call".*

## Intent

The user mostly launches apps with vicinae, and the thing they rely on is
that **apps are sorted by when they were last used**. They search the web
(Google) only rarely. They want the launcher to be Vesta's front door too:
reaching the shell's own views, quick-settings switches and Settings pages,
and the extra actions apps offer (a browser's "New private window").

From four mockups (spotlight bar, vicinae/Raycast panel, full-screen app grid,
3D sphere) they picked **two forms of one launcher**:

- **Spotlight** (Apple Spotlight style): just a search bar; results appear as
  you type, everything in one list.
- **Grid** (Launchpad / GNOME style): full screen, every app as an icon, most
  recently used first.

Each form has its own keybind.

Success: SUPER+Space, a few letters, Enter launches the app; the apps used
most recently are always the quickest to reach; "Toggle night light" or "Open
Display settings" works from the same bar.

## Goals

One new component, **`launcher`** (`components/launcher/`), installable on its
own like every component.

### Spotlight

- A search bar near the top third of the focused monitor, centred. Empty
  until something is typed; then one result list below it.
- Results can be:
  1. **Apps**: every desktop entry Quickshell lists (`DesktopEntries.applications`,
     which already leaves out Hidden / NoDisplay ones).
  2. **App actions**: each app's desktop-file actions, as their own rows
     ("Zen Browser: New private window").
  3. **Vesta commands**, only for components that are installed (Claude's
     call on the exact list): open the overview's focus view and grid view,
     open the power screen, open the wallpaper picker, open quick settings,
     open Settings, switch to each installed mode ("Switch to Normal mode").
  4. **Toggles** — every on/off switch quick settings has, named
     "Toggle <name>", that flips it right there **without opening anything**:
     Wi-Fi, Bluetooth, Do not disturb, Caffeine, Night light; and Power
     profile, which cycles like its tile ("Next power profile", Claude's call
     on the wording). A row shows the current state ("On"/"Off") as its
     subtitle. A toggle only appears when the thing it flips works in this
     install (e.g. Do not disturb needs notifications; Bluetooth needs an
     adapter), the same rules quick settings uses to hide its tiles.
  5. **Settings pages**, named "Open <page> settings", opening Settings on
     that page. Only pages Settings would show (it already hides pages whose
     component isn't installed), and only when the `settings` component is
     installed.
  6. **Web search** (Claude's call): once something is typed, the row
     "Search Google for '<text>'", opening the default browser.
  7. **Run in terminal** (user-decided): once something is typed, the row
     "Run '<text>' in terminal", which runs the typed text as a shell command
     in a new terminal (the same terminal choice as terminal apps). The
     terminal stays open at a shell once the command ends, so its output can
     be read (Claude's call: `sh -c '<text>; exec $SHELL'`).
- Each row: icon, name, and a small kind label on the right (App, Action,
  Vesta, Toggle, Settings, Web), as in the chosen mockup.
- Ranking: rows are ranked by how well they match the typed text (name, and
  for apps also generic name and keywords) plus a bonus for recently used
  rows in proportion to their place in the record (user-decided after trying
  it, 2026-11-02: use should weigh more than a tie-break). The record also
  counts opens, and its order is most opened first, then most recent (user,
  2026-11-02: apps opened once shouldn't jump above their list); among equal
  scores, that order decides. The two fixed rows always
  come last: web search, then run in terminal.
- Keys: ↑/↓ move, Enter runs the selected row, Esc closes. Running anything
  closes the launcher.

### Grid

- Full screen on the focused monitor, over a dimmed/blurred desktop, with a
  search field at the top.
- **Apps only**, also when typing: typing filters the grid; it never shows
  commands, toggles or Settings pages (user-decided).
- Order: most recently used first; apps never used after them, alphabetically
  (Claude's call). While typing: same ranking as spotlight's apps.
- Arrow keys move in two dimensions, Enter launches, Esc closes, click
  launches.
- **App actions in the grid** (Claude's call): right-click an icon for a
  small menu of its actions.

### Both

- **"Last used" is one record shared by both forms**, kept across restarts in
  Vesta's state directory (`~/.local/state/vesta/`). Launching an app or one
  of its actions counts as using that app. Running a command, toggle or
  Settings row counts as using that row, so it too ranks up among equal
  matches.
- **Starting order.** A fresh record is empty: never-used apps sort
  alphabetically after used ones, and the order builds up from launches.
  There is no import (vicinae's own record is empty) and no seeding feature.
  For this user, once at install, the record is written with their rough
  current order, most recent first (user-given): `zen-private` (their own
  `~/.local/share/applications/zen-private.desktop`), `yazi`,
  `org.fooyin.fooyin`, `steam`, `zen`, `ferdium`, `org.kde.dolphin`,
  `darwan`. This is a one-off step of the build, not product code.
- Apps started from outside the launcher (a keybind, a terminal) don't count;
  only what the launcher runs is recorded (Claude's call: this is what vicinae
  does, and it needs no watching of windows).
- **Tab switches between the forms** (Claude's call), keeping the typed text
  where it makes sense.
- Launched apps start detached from the shell, so restarting Vesta doesn't
  kill them.
- **Terminal apps** (`Terminal=true`, e.g. Yazi, btop; Quickshell's
  `execute()` ignores that flag) open inside a terminal (Claude's call):
  `xdg-terminal-exec` when installed, else `$TERMINAL`, else `kitty`, run with
  `-e` and the app's command. They are listed like any other app.
- IPC, like every component: `qs -c vesta ipc call launcher spotlight` and
  `... launcher grid` (each toggles: pressing the same key again closes).
- Plain look in Normal mode, with a choreography kind per form so themed
  modes can restyle both later.

## Keybinds (Claude's call)

- SUPER+Space → spotlight (vicinae's key today; Claude's call).
- SUPER+Enter → grid (user-decided; unbound in their config today).

Like the overview, the user adds the lines to their own Hyprland config; the
docs give them. Moving off vicinae (removing its bind and `vicinae server`
from autostart) is the user's step; the install doesn't touch their config.

## Non-goals

- Clipboard history and an emoji picker (vicinae has both; the user doesn't
  want them).
- Calculator, file search, unit conversion, extensions/plugins.
- Choosing a search engine (Google only for now).
- Counting launches made outside the launcher.
- Themed looks per mode (that comes with the themed modes).

## Anti-goals

- The recently-used order must never be wrong or reset: a launcher that loses
  its history on restart, or orders by something other than last use, fails
  even if it works otherwise.
- A toggle row must never open a window or panel; it just flips the switch.
- Typing must never feel laggy: results update on every keystroke.

## Constraints

- Vesta conventions (`docs/core.md`): settings in `core/Settings`, shared
  state in `services/`, pure logic in `services/lib/*.js` with unit tests in
  `tests/`, component docs in `docs/components/launcher.md`, `deps` file,
  registry entry, install test. Small readable files.
- Toggles and commands must call the same services the quick-settings tiles
  and other components call (Network, Bluetooth, Notifs, Caffeine, NightLight,
  PowerProfile, OverviewPanel, PowerPanel, WallpaperPanel, QuickSettings,
  SettingsPanel, Mode), not reimplement them. Where a component's open/close
  state isn't yet reachable from `services/` the way the panels above are,
  the builder adds that seam.
- Live tests must not inject keys while the Darwan lock is up or into the
  user's windows (see project memory); launches in tests use a test hook
  rather than starting real apps.

## Notes for the builder

- The Settings page list lives in `components/settings/SettingsWindow.qml`;
  it moves into `services/` so the launcher can read it (one list, not two).
  Its "Wallpaper" entry isn't a page: it opens the wallpaper picker, so the
  launcher offers it as the "Open wallpaper picker" command instead.
- The caffeine inhibitor lives in the quicksettings component, so "Toggle
  Caffeine" only appears when quicksettings is installed.
- Enter starts a new copy of the app (as vicinae does today, `defaultAction:
  "launch"`); it does not focus a running one.

## Left to the builder

- Exact match scoring (substring vs fuzzy), within the ranking rule above.
- Grid size and columns per screen size; icon size; paging vs scrolling.
- File format of the last-used record.
- How icons are looked up (Quickshell's icon lookup) and the fallback icon.
- Whether the two forms share one window or have one each.

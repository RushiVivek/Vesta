# Core

How the shell is put together. Read this before any component guide.

## Three layers

| Layer | Folder | Job |
|---|---|---|
| Components | `components/<name>/` | Things you see: bar, launcher, notifications… Each one stands alone; `shell.qml` loads `components/<name>/Main.qml` for every installed component. |
| Services | `core/`, `services/` | Plumbing written once: settings, colours, the active mode, Hyprland, audio, network… Components read these; they never talk to the system directly. |
| Modes | `modes/<name>/` | How things look, move and sound. Switching mode changes no component code. |

`installed.json` (written by `install.sh`) says which components and modes this copy has. Without it (running from the repo) everything loads. See `core/Registry.qml`.

## Core singletons

- **`Paths`**: config dir (`~/.config/vesta`), cache dir (`~/.cache/vesta`), data dir (`~/.local/share/vesta`: things a build step made from the user's own files, like a mode's sprite figures), the shell's own dir.
- **`Sounds`**: `play(name, cooldownMs)` plays the current mode's sound `name` (`ModeDef.sounds`) with `pw-play` at `Settings.modeSoundVolume`. Silent, without an error, when the mode has no such sound, its file is missing, `Settings.modeSounds` is off, the default output is muted, or any mode sound played in the last `cooldownMs` (default 1.5 s, so repeats don't wear thin; 0 skips the gap). The guard is `core/lib/sounds.js` (tests: `tests/tst_sounds.qml`).
- **`Settings`**: `settings.json`. `mode`, `normalPalette` (`"wallpaper"` or a palette family), `scheme` (`"dark"`, the default, or `"light"`) `normalLockTheme` (Darwan theme for Normal; `""` leaves Darwan alone) `nightLight` (night light on/off), and the idle and battery keys listed in `docs/components/idle.md`. The keys the Settings window (`docs/components/settings.md`) owns: `motionSpeed` (0.5-2), `reduceMotion`, `switchFigure`/`switchSkin`/`switchSize` (a mode's switch animation figure; see the sprite engine), `visitChance` (0-0.5: the chance each minute that the mode's visitor drops in; `docs/components/visitor.md`), `cursorSize` (px; 0 = Hyprland's own, from `HYPRCURSOR_SIZE`/`XCURSOR_SIZE`), `modeCursors` (`{ mode: theme }`: a cursor theme chosen for a mode instead of its own), `barPosition` (`"top"`/`"bottom"`), `clock24h`, `clockSeconds`, `barLayout` (`{ left, center, right }`; `barHidden`, the older list of hidden items, is read only until it's saved), `notifPosition`, `notifTimeout` (seconds), `dndSchedule`/`dndFrom`/`dndTo`/`dndFullscreen`, `mutedApps` (list), `suspendCommand`, `hibernateCommand`, `nightLightTemp` (K), `nightLightSchedule`/`nightLightFrom`/`nightLightTo`, and `hyprOverrides` (`{ key: { value, base } }`, an object). The overview keys (`docs/components/overview.md`): `overviewGridMode`, `overviewGridCols`, `overviewGridRows`, `altTabScope`, and `hotCorners` (`docs/components/hotcorners.md`). Hand edits apply live.
- **`Theme`**: the colours (`Theme.accent`, …), font and sizes every component uses. Colours come from the active mode, or for Normal from the wallpaper palette (`~/.cache/vesta/palette-<scheme>.json`, written by the matugen templates in `extras/matugen/`, installed with the shell; see `docs/components/wallpaper.md`) or a family in `palettes/` (`<family>-dark.json` / `<family>-light.json`). Anything unreadable falls back to Catppuccin; a bad read of the palette already showing (a file caught mid-rewrite) keeps the current colours. Colour changes fade over 300 ms. Two roles are optional: `ink` (black lines; falls back to `base`) and `highlight` (a second accent; falls back to `accent`). Shapes and lettering come from the mode's `style` (see "Frames"): `Theme.radius`, `Theme.corner(r)`, `Theme.titleFont`, `Theme.titleWeight`, `Theme.titleScale`, and `Theme.fontFamily` (all other Vesta text; `style.bodyFont`). Text in that font sizes itself with `Theme.body(px)`, scaled by `style.bodyScale`.
- **`Mode`**: the active mode and its pack. `Mode.set(name)`, `Mode.choreography(kind)`, `Mode.frame(role)`, `Mode.style(key)`, signal `switched(prev, next)`. `Mode.ready` turns true once the packs and settings have loaded; before that `current` is a placeholder, and `switched` is never emitted for the startup value.
- **`Registry`**: installed components and modes.
- **`WorkspaceLead`**: leads workspace switches for a mode with `workspaceSwitch` (see "Leading workspace switches" under Hyprland). `go(kind, target)` (the IPC `workspace go`), `fire()`, `spec`, `animated` (false under Reduce motion), signals `leadStarted(monitor, dir)` and `followed(monitor, dir)`. Rules in `core/lib/lead.js`.
- **`SwitchStage`** (placed in `shell.qml`): one click-through overlay layer per monitor (`vesta-switch`) holding the mode's `SwitchOverlay`, mapped only while it draws.

## Services

Plumbing in `services/` that components share. The wallpaper picker's three:

- **`WallpaperSettings`**: `~/.config/vesta/wallpaper.json`, read as plain JSON and cleaned by `W.normalize` (`services/lib/wallpaper.js`), so junk or a bad hand edit never crashes anything. `s` is the cleaned settings (the active profile's own `style`, `miniStrip`, `sort`, `defaultFit`, `wallhaven` and `githubRepos` repeated at the top, so they follow a profile switch), `activeFolder` the active profile's folder with `~` expanded, `set(key, value)` and `setMany({…})` rewrite the whole file cleaned (a per-profile key goes to the active profile); `refusal()` says why a write would be refused. First run writes the defaults; hand edits apply live; `ready` turns true once read.
- **`WallpaperState`**: favourites (`{ profile: [path…] }`), fits (`{ path: fit }`) and the local file of each remote wallpaper (`remoteFile`, `setRemoteFile`; `{ "profile|url": path }`) in `~/.local/state/vesta/wallpaper-favourites.json` / `wallpaper-fits.json` / `wallpaper-remote.json`. `isFavourite`, `toggleFavourite`, `fitOf` (saved fit or `defaultFit`), `setFit` (valid fits only). Read once at start; malformed content counts as empty.
- **`Wallpaper`**: sets a wallpaper (`set(path, fit)`): the user's command, the `~/.cache/current_wallpaper*` links, matugen in the background; `random()`, `rematugen()`, `stillOf(path)`, `current`; signals `done`, `failed`, `stillReady`. See `docs/components/wallpaper.md`.
- **`Wallhaven`**: the picker's Wallhaven results, a page at a time (`search`, `more`, `items`, `loading`, `error`). See `docs/components/wallpaper.md`.
- **`GithubWallpapers`**: the picker's GitHub repos: a cached list per repo, refreshed only by the user (`refresh`), folders, search, and the previews (`want`, `drop`, `previewOf`). See `docs/components/wallpaper.md`.
- **`WallpaperPanel`**: open state and `view` (`"browse"` or `"settings"`) with `toggle()`, `show(view)`, `close()` and the same 300 ms click-outside guard as `QuickSettings`.

The overview's three (`docs/components/overview.md`):

- **`Windows`**: every open window (`list`: `{ address, title, appClass, pid, workspace, monitor, x, y, w, h, floating, shown, toplevel }`, `monitor` a name, `x`/`y` relative to it, `shown` false for a window its layout hides), `order` (addresses, most recently focused first), `workspaces()` (every monitor's regular workspaces as `{ id, monitor, windows }`), `on(monitor)` (its windows' addresses), `focus(address)`, `moveTo(address, workspace)` (silent), `insert(plan, address)` (a new workspace between two, renumbering the ones above it: `insertPlan` in `overview.js`), `goTo(workspace)`, `refresh()` (a fresh read of every window's geometry: moving or resizing a floating window sends no event) and `recaptures` (`{ workspace: count }`, bumped once a move's two workspaces have been laid out again, so their pictures are retaken).
- **`LiveHidden`**: `hold(addresses)` / `release()`: keeps windows that aren't on screen drawing while a view is open (a tag plus the `vesta-live-hidden` window rule with `render_unfocused`, and `misc:render_unfocused_fps`), undone on release and at start.
- **`OverviewPanel`**: which view is open (`view`: `""`, `"focus"`, `"grid"`, `"alttab"`), the monitor it opened on, `toggle(view)` and `close()`.

Also:

- **`PowerPanel`**: whether the power screen is open (`open`, `toggle()`, `close()`, the same 300 ms click-outside guard). See `docs/components/power.md`.
- **`LauncherPanel`**: which launcher form is open (`view`: `""`, `"spotlight"`, `"grid"`), the shared typed text (`query`), `toggle(view)`, `close()`, `closeThen(act)`; `showing` waits for another Vesta panel to go first (see `docs/components/launcher.md`).
- **`SysmonPanel`**: whether the system monitor is open (`open`, `page`: `"apps"` / `"hardware"`, `show()`, `toggle()`, `close()`, the 300 ms guard); like the launcher, it closes the other panels and `showing` waits for them to go. See `docs/components/sysmon.md`.
- **`Processes`**: the user's processes grouped by app (`groups`, see `services/lib/sysmon.js`), read once a second only while `wanted`; `kill(pids, force)` (SIGTERM / SIGKILL, `failed(pids)` on error), `selfPid`, `askedAt`.
- **`Hardware`**: the system monitor's Hardware page readings (CPU, GPU, memory, disks, fans, 60-sample `history`), only while `wanted`; never wakes a sleeping NVIDIA GPU.
- **`PhonePanel`**: the phone's state (`centre`, `pinned`, `hidden`, `focused`, `app`, `monitor`, `dockScreen`, `wallpaper`), `sub` (a screen inside the app, e.g. a note being edited; Esc and back leave it first), `toggle()`, `show(app)`, `close()`, `back()` (Esc), `hide()` (Shift+Esc), `pin()`, `unpin()`, `goTo(app)`, `enter(sub)`; the rules are in `services/lib/phone.js`. Pinned/hidden/monitor live in `~/.local/state/vesta/phone.json`. Opening it closes the other panels like the launcher; the docked phone hands the keyboard back to the window it came from. See `docs/components/phone.md`.
- **`Media`**: the player to show (`player`: picked with `pickPlayer(dbusName)`, else the playing one, else the first), its track (`title`, `artist`, `album`, `artUrl`, `url`, `length`, `position`), controls (`togglePlaying`, `next`, `previous`, `seek`, `toggleShuffle`, `cycleLoop`). A screen showing the position adds 1 to `positionWatchers` while it's up.
- **`Lyrics`**: the current song's lyrics (`lines`, `synced`, `current`, `state`), looked up only while something shows them (`wantedBy` > 0): tags, a `.lrc` beside the file, the cache, then lrclib.net if `Settings.lyricsOnline`.
- **`Alarms`**: the Clock's alarms (`add`, `update`, `remove`), countdown timer, stopwatch and pomodoro, and what's `ringing` (`stop(key)`, `snooze(key)`). Runs from shell start, so alarms ring with the phone closed; aimed at the next thing due rather than polling. Rules in `services/lib/clock.js`; kept in `~/.local/state/vesta/alarms.json`.
- **`Calendar`**: events from the `.ics` files in `~/.local/share/vesta/calendar` (`events`, `save(ev)`, `remove(ev)`), watched with `inotifywait`; reminders become notifications. Parsing and writing in `services/lib/ics.js`.
- **`Weather`**: the Open-Meteo forecast (`data`, `state`) for `Settings.weatherPlace`, fetched only while something shows it (`wantedBy` > 0) and the reading is over 30 minutes old; city search (`search`, `results`, `choose`). Parsing in `services/lib/weather.js`.
- **`Notes`**: the Markdown notes in the notes folder (`notes`, `current`, `text`, `openNote`, `newNote`, `edit`, `leave`, `trash`), autosaved. Rules in `services/lib/notes.js`.
- **`Calculator`**: the Calculator's sum and this session's answers (`expr`, `history`, `press`, `reuse`). Parser in `services/lib/calc.js` (no `eval`).
- **`Clipboard`**: cliphist history (`items`, `refresh`, `copy`, `paste`, `copyAndLeave`, `remove`, `clear`, `thumb`) and the `wl-paste` watcher. Paste waits for the keyboard to return to the window you were in. Rules in `services/lib/clipboard.js`.
- **`Screenshots`** / **`Recorder`**: grim + slurp shots (`take`), gpu-screen-recorder (`start`, `stop`, `recording`, `startedAt`); both `saved(path)`. A middle phone gets out of the way first (`PhonePanel.outOfWay`). Rules in `services/lib/capture.js`.
- **`Gallery`**: the screenshots and recordings folders (`items`, `viewing`, `thumb`, `copy`, `open`, `trash`).
- **`LaunchHistory`**: the launcher's "last used" record (`record`, `use(id)`), `~/.local/state/vesta/launcher-history.json`.
- **`Apps`**: starts apps and their actions (terminal apps in a terminal), web searches and typed commands; test hook `VESTA_LAUNCH_COMMAND`.
- **`WorkspaceLayouts`** (started by the specials component): the layouts picked with SUPER+Alt+Tab, as runtime `hl.workspace_rule`s. Re-applied after every Hyprland reload (a mode switch reloads); a workspace that had windows and is empty again gets its config layout back (`pickLayout`, `settlePicks` in `services/lib/specials.js`, tests in `tests/tst_specials.qml`). Kept in `~/.cache/vesta/layouts.json`, tagged with the Hyprland instance so a new login starts clean.
- **`FocusReturn`** (started by `shell.qml`): when a Vesta panel that held the keyboard (launcher, Settings, power, quick settings, wallpaper, sysmon, the background-apps menu and layout picker, the middle phone) lets go after you switched workspace meanwhile, keeps you there: Hyprland would hand the keyboard to the last window it had and pull you back to its workspace. It gives the keyboard to a window on the workspace you're on, or returns you there if Hyprland already jumped (`afterRelease` in `services/lib/phone.js`). The docked phone does the same itself (`PhonePanel.backTarget`); the overview is left alone. Hyprland has no "focus nothing", so on an empty workspace the old window keeps the keyboard until you click or switch.
- **`AppFocus`**: `bringForward(desktopEntry, appName)` brings an app's window forward and Hyprland switches to its workspace: the window that turns urgent within 0.8 s, else the most recently used one of that app (`N.appWindow`), else the app started from its desktop entry. Notifications use it on a click (`docs/components/notifications.md`).

## A mode pack

`modes/<name>/ModePack.qml` is a `ModeDef`:

| Property | Meaning | Unset |
|---|---|---|
| `colors` | a full palette (roles in `core/lib/palette.js`), or `null` for Normal's palette | Normal's |
| `choreographies` | `{ kind: Component }`, one per kind of moving thing (`bar`, `panel` (small panels and menus), `window` (Settings), `switcher` (Alt+Tab), `picker` (wallpaper picker), `popup`, `osd`, `overview`, `power`, `spotlight`, `appgrid`, `sysmon`, `phone`) | Normal's, per kind |
| `frames` | `{ role: Component }`: how each kind of surface is drawn (see "Frames") | Normal's, per role |
| `style` | `{ corners, titleFont, titleWeight, titleScale, bodyFont, bodyScale, fillScreen, hangGap, vestaIcon }`; `vestaIcon`: layers (`[{ path, fill }]` or `{ path, stroke, width }`, SVG paths in a 24 x 24 box, drawn in order) for the bar's Vesta button instead of Vesta's own icon; `fillScreen`: full-screen views (the system monitor) fill the screen under the bar instead of an inset panel; `hangGap`: px between the bar and panels that open from it | Normal's, per key |
| `lingerMs` | how long windows stay mapped after closing, so the mode's longest exit plays (`Linger`) | Normal's (300) |
| `figures` | folder under `Paths.dataDir` with the mode's built sprite figures (see "Sprite animations") | none |
| `sounds` | `{ name: fileName }`: the mode's named sounds, files in `Paths.dataDir/sounds/<mode>/` (never in git), played by `Sounds` | none |
| `hyprLua` | Lua applied through `hyprctl eval` while active | nothing applied |
| `lockTheme` | Darwan theme id to switch the lockscreen to | Darwan left alone |
| `matugen` | absolute path to a `matugen json` colour file for the apps, or `null` for colours from the wallpaper | Normal's (`null`) |
| `wallpapers` | `{ name, folder, first }`: the mode's read-only profile in the wallpaper picker; `first` is opened the first time | Normal's (`null`) |
| `cursor` | `{ theme, size }` (no size: yours), set for Hyprland and GTK while the mode is on | Normal's (`null`, your own) |
| `workspaceSwitch` | `{ overlay, curve, ms }`: the mode plays `overlay` (a `Component` whose root is a `core/SwitchOverlay`) before each keyboard workspace switch, and Hyprland slides on `curve` (`[x1, y1, x2, y2]`) over `ms` | Normal's (`null`: your binds and animation) |
| `visitor` | a list of `SpriteMove` Components: the figure's visit, played now and then by [visitor](components/visitor.md) | Normal's (`null`: no visits) |
| `powerView` | a `Component` that shows the power screen's actions instead of the ring (its interface is in [power](components/power.md)) | the ring |
| `overviewView` | a `Component` that lays out the overview's focus view instead of the strip (its contract is in [overview](components/overview.md)) | the strip |

**Fallback rule:** anything a mode leaves out comes from Normal, so Normal must define everything. A mode only has to describe what makes it different. The `debug` pack defines colours and Lua only, and is the test that fallback works.

Components and modes may import `qs.core` and `qs.services` only. Quickshell registers a `qs.*` module only if `shell.qml` imports it, so a new shared module must be added there too.

**Every component and mode folder needs a `qmldir`** listing its other files (`FadeSlide 1.0 FadeSlide.qml`). Those folders are loaded by path at runtime, and without it their files can't see each other as types. `Main.qml` and `ModePack.qml` are entry points and stay out of it. `tests/qmldir_test.sh` fails if a file is missing. Don't name a file after a singleton it uses (the bar's pills are `WorkspacePills`, not `Workspaces`), or the file hides the singleton.

## Choreography: how things move

A component wraps whatever appears and disappears in a `ModeSurface`:

```qml
ModeSurface {
    kind: "panel"
    shown: panelOpen
    anchorItem: theButtonThatOpenedIt
    // content…
}
```

`ModeSurface` asks the active mode for its choreography for that kind, and hands it the content to move. A `Choreography` must follow these rules, because **input never waits for animation**:

- it animates only how things look (opacity, scale, rotation, a position offset);
- it shows the content the moment it starts appearing, and hides it only after the leaving animation ends;
- it divides its durations by `speed` (the Motion speed setting, 0.5-2, on the `Choreography` base);
- it never touches focus or `enabled`, so you can type and click mid-animation.

`ModeSurface` also hands on `reason` (why it's leaving: `clicked`, `cleared`, `timeout`, `closed`, or empty; set before `shown` turns false), `urgent` (an urgent notification) and `body` (the part that hangs inside a full-screen view; null = all of it).

The `overview` kind gets the whole full-screen view as its target and, as `anchorItem`, the workspace card it opens from or goes to; Normal's (`Zoom`) scales the view up until that card covers the screen and back, so the desktop seems to shrink into its card.

Something that appears already showing (a new popup, the bar at startup) plays its entrance. When the mode switches, the new choreography takes over instantly without replaying one. If a mode has no choreography for a kind (`null`, or a kind nobody defines), the content just appears and disappears instantly. The same happens for every kind while Reduce motion is on (`ModeSurface` loads no choreography); turning it on or off leaves whatever is showing in place.

## Frames: how things are drawn

Choreographies decide how things move; frames decide how they're drawn.
Where a component would draw its own background it places a `ModeFrame`,
and its content goes inside:

```qml
ModeFrame {
    role: "panel"
    // Normal's look, as hints:
    radius: Theme.radius
    color: Theme.base
    borderWidth: 1
    borderColor: Theme.overlay
    // content…
}
```

The active mode's frame for that role is drawn behind the content
(`core/Frame.qml` is the base type).

**Roles** (`FRAME_ROLES` in `core/lib/modes.js`):

| Role | Draws |
|---|---|
| `bar` | the bar |
| `panel` | any floating window or menu |
| `bubble` | a notification |
| `osd` | the volume/brightness popup |
| `pill` | a workspace in the bar |
| `title` | the backing of a heading |
| `card` | an inner box that stands out |
| `button` | a standalone button |
| `scrim` | the dimming behind full-screen views |
| `device` | the phone's case |
| `control` | a tile, button, choice, tab, list row or text field inside a panel |
| `track` | a slider's or switch's track |
| `knob` | a switch's knob |
| `caption` | a display box: the phone's big time, a ringing alarm (Normal: none) |
| `tile` | an app's tile on the phone's home screen |
| `badge` | an app's number key on its tile |
| `tag` | a small label box: an app's name, the date, key hints (Normal: none) |
| `strip` | a bar across the phone's screen: status, navigation (Normal: none) |
| `key` | a key on the phone's navigation bar |

**What goes in and out:**
- **In**, from the component:
  - the state (`active`, `urgent`, `filled`), and `index`: its place in a row of the same thing (a mode may colour app tiles in turn);
  - the **hints**: `radius`, `color`, `borderColor`, `borderWidth`, `textColor`, `mutedColor`. These are what Normal draws. Normal's one frame, `modes/normal/Plain.qml`, draws exactly the hints, so Normal looks the way components drew themselves before. Another mode may use a hint (a round button staying round) or ignore it.
- **Out**, from the frame:
  - `foreground`, `muted`, `emphasis` and `alert`: colours that read on it. A white speech bubble wants dark text; the red comic bar wants yellow accents, not red.
  - `heading`: the colour for a heading on it (a notification's title).
  - `letterShadow`: an ink drop under heading letters (transparent: none).
  - `capitalization` and `strong`: how text on it is set (a comic button's label in bold capitals). Text inside a control uses them.
  - `extraHeight`: room it needs below the content (a bubble's tail).
  - `inset`: how much a hard shadow takes from the right and bottom edges. Fixed-size layouts add it, or keep their content clear of it.
  - `padding`: room it wants around its content (a tag around a label). Components that size a box to its text add it on each side.
  - `letterSpacing`: extra room between letters on it (a caption's big numbers).
  - `tilt`: degrees the component may turn itself by (a comic caption at a slant). Only components where that suits (the phone's time) apply it.
- The bar's items read the bar frame's colours through `BarColors` (`components/bar`).

**Rules for a frame:**
- Background only: no input, no focus.
- It draws inside its own bounds, since windows clip.
- Switching mode swaps only the frame, so focus and scroll positions survive.

**Headings** are `ModeTitle { text; pixelSize }`. That's the `title` frame
(Normal: none) with the text in `Theme.titleFont` at
`pixelSize * Theme.titleScale`. Display text that isn't a heading (the
phone's big time, timers) uses `Theme.titleFont` at `Theme.title(px)`.

**`style.corners`** scales corners:
- `Theme.radius` is `10 * corners`.
- `Theme.corner(r)` scales a radius a component picked itself (a pill's `height / 2`).
- Things round by meaning (a switch knob, a dot) keep their own radius.

**`tests/frames_test.sh`** fails if a file with a `ModeSurface` draws nothing
through a frame, so no part keeps Normal's look in a themed mode. A surface
drawn entirely by another file is listed in its `DRAWN_BY` map.

**Tests** see `qs.core` through the stand-in module in `tests/stubs`:
`QML_XHR_ALLOW_FILE_READ=1 qmltestrunner -import tests/stubs -input tests`.

## Hyprland

`core/Hypr.qml` keeps Hyprland in step with the mode. **The shell never edits files in `~/.config/hypr`**; your config stays yours.

- Switching to a mode with `hyprLua`: the Lua is applied on top of your config with `hyprctl eval`.
- Leaving such a mode: `hyprctl reload`, which re-reads your own files. This also clears leftovers when going from one themed mode straight to another.
- Hyprland forgets eval'd settings on every reload (yours or ours), so on each `configreloaded` event the current mode's Lua is applied again. A reload is never answered with a reload, so there's no loop.
- One rule is always applied, whatever the mode: Hyprland doesn't animate Vesta's own layers (namespace `vesta-*`), because the mode already animates them and the two ran on top of each other.
- On startup the current mode is applied. The shell remembers the Lua it last applied (`~/.cache/vesta/applied.lua`), so if it stopped while a themed mode was active (crash, restart, settings edited while off) and that's no longer wanted, it reloads it away.
- Commands to Hyprland and Darwan run one at a time, in order, so a quick switch there and back can't end with the wrong settings applied. A queue entry is `{ command, done }`; reads pass `done(stdout)`.
- `Hypr` also owns the Settings window's **overrides** (`docs/components/settings.md`): `setOption(key, value, live)`, `setMonitor(description, value, live)`, `resetOverrides(prefix)`, `readOptions(keys, done)`, and `holdMonitor(description, previous)` / `releaseMonitor()` (a display change on trial: checks skip that monitor, and the old state is kept in `display-pending.json` and restored at the next start if the shell stops first; that undo waits for the startup check's read and is skipped if it would turn off the last screen that's on), with `Settings.hyprOverrides` as the record. One queued `hyprctl -j --batch` reads every overridden option plus `monitors all`; once the reply is in, re-applies are queued and `overridesChecked` is emitted. The check runs at startup (after the mode is applied), on `monitoraddedv2` (every monitor override, re-apply only) and on a hand edit of `hyprOverrides`. On `configreloaded` the read is queued **before** the mode's Lua, so it sees the config's own values; re-applies land after the Lua. A monitor override that would turn off the last monitor that is on is never re-applied, and one whose value isn't a whole monitor state (`overrides.validMonitorValue`) is dropped.
- If the mode has a `lockTheme`, `darwan set lock.theme <id>` runs too. Failures (e.g. Darwan not installed) are logged, never fatal.

The rules live in `hyprActions()` in `core/lib/modes.js` and are unit-tested.

### Mode look

`services/ModeLook.qml` changes what a mode needs outside Vesta's own drawing; the decisions are in `services/lib/modelook.js` (unit-tested). Entering a mode: its `matugen` file is imported (`Wallpaper.matugenJson`, so kitty, GTK, yazi and `~/.config/hypr/colors.lua` change through your own matugen templates), its wallpaper is set (the last one used in that mode, else `first` from its folder; if that file is gone, a random one from the folder) and its cursor goes on (`hyprctl setcursor`, plus gsettings `cursor-theme` for GTK). While a mode has fixed colours, setting a wallpaper doesn't run `matugen image` (`Wallpaper.fixedColours`). The cursor size is the Cursor size setting (Settings → Look), or Hyprland's own; changing it applies at once (`hyprctl setcursor`, and gsettings `cursor-size` for GTK). Back in Normal: the colours are re-made from the wallpaper on screen (so the mode's fixed ones go even if the next step fails), then your wallpaper is set again (which makes its own colours), Hyprland's cursor returns to `XCURSOR_THEME`/`XCURSOR_SIZE`, and gsettings to the value saved on leaving Normal. A hop from one mode to another keeps your values. A theme chosen for a mode in Settings → Look (`modeCursors`) replaces the mode's own cursor, and in Normal yours; it goes on as soon as it is chosen, and while Normal has one, your gsettings value stays saved until the choice is cleared. A value that is a mode's own (its cursor theme, a file in its wallpaper folder) or the `~/.cache/current_wallpaper*` link is never saved as yours.

The state is in `~/.local/state/vesta/mode-look.json`: `applied` (whose look is on the desktop), `normalWallpaper`, `lastWallpaper` (per mode) and `gtkCursorBefore`. At startup, if `applied` isn't the current mode (a crash mid-mode, or the mode changed while Vesta was off), it switches from `applied` like a normal switch. Otherwise, and after every `configreloaded`, the cursor alone is set again: Hyprland doesn't keep a `setcursor` across a restart or reload. Failures are logged, never fatal.

## Commands

Every component's commands, with suggested binds: [`ipc.md`](ipc.md).

```sh
qs -c vesta ipc call mode list          # installed modes
qs -c vesta ipc call mode get
qs -c vesta ipc call mode set debug     # prints the active mode (unchanged if refused)
```

(Running from the repo: `qs -p <repo>` instead of `qs -c vesta`.)

### Leading workspace switches

A mode with `workspaceSwitch` gets two more things in its Lua (`leadLua` in `core/lib/lead.js`): Hyprland's workspace slide on the mode's curve and length (divided by Motion speed, re-applied when that setting settles), and `core/lead.lua`.

- **Why it reads your config:** Hyprland's dispatchers are opaque. `hyprctl binds` shows `HL.Dispatcher(focus)`, never "workspace 3", and the Lua API can't list binds. So `lead.lua` runs your `hyprland.lua` again inside Hyprland, in a sandbox with a fake `hl` that only writes binds down (it understands `require`, including `"./dir/*"`). Nothing in that run reaches Hyprland, and the files are only read.
- **What it reroutes:** each keyboard bind to `focus({ workspace })`, or to `window.move({ workspace })` that follows the window. The key is unbound and bound again to `test "$(qs -p <shell> ipc call workspace go <focus|move> <target>)" = ok || hyprctl dispatch <the same dispatch>` (`test`, because Hyprland's exec reads a leading `[ … ]` as window rules), with the bind's own options. `go` answers `ok`; anything else (Vesta not running, or running without the handler, where `qs` still exits 0) and the key switches through Hyprland directly. Other binds on the same key are bound again as they were.
- **What it leaves alone:** mouse binds (SUPER+wheel), Lua-function binds, binds in submaps, special workspaces, moves with `follow = false`, and any key sharing a bind it can't copy exactly. Those switches, and anything else Vesta didn't start (swipe, the overview, other tools), show the mode's follow animation instead.
- **Safety:** reading stops after 100,000 calls into the fake `hl` (a loop waiting on a value the fake never gives). Whatever was read before an error still counts. A press during a windup sends the pending switch first, then the new one at once; a press within a slide of the last switch (a held or mashed key) goes at once too, shown as a follow. A config retrying `hl` calls under its own `pcall` can't catch the stop. If the overlay never fires, the switch goes after 1 s.
- **Leaving the mode** reloads Hyprland, which brings your own binds and animation back.
- Tests: `tests/tst_lead.qml` and `tests/lead_lua_test.sh` (fake configs in `tests/lead_fixture*`, run with `lua5.5`).

### The sprite engine (animations made of moves)

A mode can draw its switch animation, and how its panels and popups come and go, with sprite figures and moves instead of hand-written animations. Spider-Man's swing, hanging panels and notification bubbles are built this way; another mode (Iron Man flying across, say) reuses it with its own moves and figures.

- **`SpriteSwitch`** (a `SwitchOverlay`): set as the mode's `workspaceSwitch.overlay` root. It takes two lists of `SpriteMove` components: `leadSequence` for a switch the mode leads (the move marked `fires` ends the windup; the switch is dispatched then) and `chainSequence` for a quick press while the figure is out, or a switch Vesta didn't start (no windup; a chain starts from the current pose). It keeps the seam and the workspaces' position in step with Hyprland's slide (`seamX`, `bezier` in `core/lib/sprites.js`), draws the pose with a `SpriteLayer`. Times run at Motion speed.
- **`SpriteChoreography`** (a `Choreography`): the same for one panel or popup. `enterSequence` brings it in, `exitSequence` (or `exitFor(reason)`, by why it's leaving) takes it out; the moves' poses also say where the panel is (`pose.target`: offset, turn, opacity), so the panel and the webs around it share one clock and one window (the window covers the screen: `core/lib/place.js`). After the entrance the last pose is held, and asked again when the panel's place changes. Closing mid-entrance carries on from where things are. `allowFigure` and `Settings.figureChance` (urgent: always) decide whether the figure plays this time (`c.figure`). A mode uses one by writing a file whose root is a `SpriteChoreography` listing its own moves, and naming it in `choreographies` for a kind (Spider-Man's are in `modes/spiderman/hang/`); Iron Man would write his thruster moves the same way. Tests: `tests/tst_spritechoreo.qml`.
- **`SpriteLayer`**: draws a pose: every web in `pose.lines` (the pack's `web` tile, or `fallbackStrip` without figures), every frame in `pose.splats`, the figure and a sound-effect word, and plays `pose.sound` (`{ name, at, cooldownMs }`) once per `at`.
- **`Sp.advance`** (`core/lib/sprites.js`): steps a list of moves; both players use it.
- **Carried windows**: for a move-and-follow press, `WorkspaceLead.carry` names the window going along; `SwitchStage` hands overlays a `carryRect()` giving its rect on that monitor (from Hyprland's own layout position, refreshed every 100 ms while it's drawn), and moves may tie a second web (`pose.lines`) to it.
- **`SpriteMove`**: one animation, one file. `end(c)` says when it ends; `pose(c, t)` says what's drawn at time `t`. The context `c` (documented in `core/SpriteMove.qml`) gives the screen, direction, ground, the seam's position at any time, when the slide starts, the pose the move started from and the figure's frames. Adding an animation = writing a move and listing it.
- **`Figures`** (singleton) and **`SpriteSource`**: the mode's built figures (`ModeDef.figures`) for every surface. `SpriteSource` reads them — `Paths.dataDir/<figures>/index.json` and the picked skin's `frames.json` — following Settings `switchFigure`/`switchSkin` (`pickFigure`). `SwitchStage`, `SpriteChoreography` and Settings → Look read them through `Figures`. Both files are watched.
- **Figures** are built by the mode from the user's own files (never in git): `<pack>/<skin>/<frame>.png` plus `frames.json` = `{ frames: { name: { w, h, hx, hy } }, roles: { run, shoot, swing, flip, land, stand, fall, fire, cling, … }, rotate, web, tip, tipEnd, shot, burst }` (`hx`, `hy`: the raised hand). Role names are the mode's own; the engine only reads `stand` (for the size) and `web`.
- Size: `Settings.switchSize` × about 130 px standing on a 1080 px screen (`scaleFor`), in quarter steps.
- Tests: `tests/tst_sprites.qml`.


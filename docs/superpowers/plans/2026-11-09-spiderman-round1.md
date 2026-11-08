# Spider-Man mode, round 1: the mode switch Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Switching to Spider-Man mode changes everything outside Vesta's own
drawing: app colours (kitty, GTK, yazi) through matugen, the wallpaper (from
the mode's own profile), the cursor (apps too) and Hyprland borders. Switching
back, or starting up after a crash mid-mode, restores the user's own exactly.

**Architecture:**
- **ModeDef** gains three declarations: `matugen` (a fixed colour file),
  `wallpapers` (a virtual profile) and `cursor`.
- **A new `ModeLook` service** turns a mode switch into actions: run matugen,
  set the wallpaper, set the cursor. It keeps a small state file, so the user's
  Normal wallpaper and cursor survive a crash. The decisions live in a pure,
  unit-tested JS library (`services/lib/modelook.js`); the QML service only
  runs them.
- **The wallpaper picker** shows mode profiles alongside the user's own,
  without ever writing them to `wallpaper.json`.
- **The palette** gains two optional roles, `ink` and `highlight`, that Normal
  palettes don't need.

Round 2 (the comic look on every Vesta part) builds on this.

**Tech Stack:** Quickshell/QML, JS libraries tested with `qmltestrunner`,
bash, matugen 4.2 (`matugen json`), hyprcursor-util, `gsettings`, Hyprland 0.57
Lua (`hyprctl eval`).

**Spec:** `docs/superpowers/specs/2026-11-09-spider-man-mode-design.md` (and
the main spec `docs/superpowers/specs/2026-10-23-multimode-shell-design.md`)

## Global Constraints

- The shell never writes any file in `~/.config/hypr`. Hyprland changes are
  applied with `hyprctl eval` and reverted with `hyprctl reload`. The mode's
  colours reach `~/.config/hypr/colors.lua` only through the user's own matugen
  templates.
- Restoring Normal must be exact: wallpaper, the app colour files (re-run
  `matugen image` on the Normal wallpaper), Hyprland cursor, gsettings
  `cursor-theme`, borders. This must also hold after a crash or restart
  mid-mode.
- Mode wallpaper profiles are virtual: never written to `wallpaper.json`, can't
  be renamed, removed or re-pointed, and show in the picker in every mode.
- Setting a wallpaper while a mode with fixed colours is active never runs
  `matugen image`.
- Copyrighted wallpapers stay out of the repo. Spider-Man's folder is
  `~/Pictures/vesta-modes/spider-man`, and its default is
  `wallhaven-21z7w6.jpg`.
- Mode name `spiderman`, display name `Spider-Man` (install.sh already uses
  `--modes spiderman,sekiro` in its help).
- The cursor theme is original art, so it may live in the repo. Name
  `vesta-spider`, size 24.
- Small files with one job each, and comments that explain *why*
  (docs/core.md and the main spec).
- Live-test safety (project memory): never two `qs -c vesta` instances (check
  `pgrep -af "qs -c vesta"` after any restart). No injected keys; the user does
  the hands-on checks.
- Tests run with
  `QML_XHR_ALLOW_FILE_READ=1 /usr/lib/qt6/bin/qmltestrunner -input tests`,
  plus `tests/qmldir_test.sh` and `tests/install_test.sh`. All must pass at
  the end of every task.

## Review Focus

1. **The user never set a wallpaper through Vesta** (`Wallpaper.current` is
   `""` on entering the mode). Leaving must not leave the Spidey wallpaper's
   colours on the apps: with no Normal wallpaper to restore, it keeps the
   current wallpaper and re-runs matugen on it. Tested in Task 4
   (`test_leaveWithoutNormalWallpaper`).
2. **The mode's folder is missing or empty.** Entering still applies colours
   and cursor. The wallpaper set fails quietly (logged) and the current
   wallpaper stays. Tested in Task 4 (`test_enterPicksDefaultThenLast`); the
   failure path is checked live in Task 7.
3. **A user profile already named "Spider-Man".** Both must stay reachable:
   the mode's is shown as `Spider-Man (mode)`. Tested in Task 3
   (`test_modeProfileNameClash`).
4. **Switching mode → mode** (Spider-Man → debug → Normal). The Normal
   wallpaper and saved cursor must survive the middle hop and not be
   overwritten by Spidey values. Tested in Task 4 (`test_modeToModeKeepsNormal`).
5. **The state file is corrupt or hand-edited.** It's read as defaults, and
   nothing crashes or restores garbage. Tested in Task 4
   (`test_parseStateJunk`).

---

## File structure

| File | Job |
|---|---|
| `core/lib/palette.js` | adds `OPTIONAL_ROLES` and `complete()` |
| `core/Theme.qml` | exposes `Theme.ink`, `Theme.highlight` |
| `core/ModeDef.qml` | adds the `matugen`, `wallpapers` and `cursor` properties |
| `core/lib/registry.js` | adds `"spiderman"` to `ALL_MODES` |
| `modes/spiderman/ModePack.qml` | the mode: colours, files, borders Lua |
| `modes/spiderman/matugen.json` | fixed app colours for `matugen json` |
| `modes/spiderman/cursor/` | cursor SVG sources, build script and the built `vesta-spider` theme |
| `services/lib/wallpaper.js` | adds `withModeProfiles()` and `matugenArgs()` |
| `services/WallpaperSettings.qml` | combined profile list, session pick |
| `services/Wallpaper.qml` | adds `matugenJson()` and `ready`; skips image matugen in fixed-colour modes |
| `components/wallpaper/ProfilesBlock.qml`, `PickerWindow.qml`, `SettingsView.qml` | use the session pick; hide mode profiles from editing |
| `services/lib/modelook.js` | pure logic: what a switch does, plus the state file |
| `services/ModeLook.qml` | runs it: state file, startup, cursor re-apply |
| `shell.qml` | starts `ModeLook` at startup |
| `install.sh` | installs mode cursor themes into `${XDG_DATA_HOME:-~/.local/share}/icons` |
| `docs/core.md`, `docs/components/wallpaper.md`, `docs/modes/spiderman.md` | docs |
| tests | `tst_palette.qml`, `tst_wallpaper.qml`, `tst_modelook.qml` (new), `tst_registry.qml`, `tst_spiderman.qml` (new), `install_test.sh` |

---

### Task 1: Optional palette roles `ink` and `highlight`

**Files:**
- Modify: `core/lib/palette.js`, `core/Theme.qml`
- Test: `tests/tst_palette.qml`

**Interfaces:**
- Produces:
  - `P.OPTIONAL_ROLES = { ink: "base", highlight: "accent" }`, mapping each
    optional role to the role it copies when missing.
  - `P.complete(p) -> palette|null`: `validate(p)`, then a copy with each
    missing or invalid optional role filled from its source role.
  - `Theme.ink: color`, `Theme.highlight: color` (they fade like the others).

- [ ] **Step 1: Write failing tests** in `tests/tst_palette.qml`:
  - `test_completeFillsOptional`: `P.complete(mocha)` has
    `ink === "#1e1e2e"` and `highlight === "#cba6f7"`, and `mocha` itself is
    unchanged.
  - `test_completeKeepsOwn`:
    `P.complete(Object.assign({}, mocha, { ink: "#0b0b0f", highlight: "#ffd23f" }))`
    keeps both values.
  - `test_completeBadOptional`: `ink: "red"` is replaced by the base colour.
  - `test_completeInvalid`: `P.complete(without(mocha, "accent")) === null`.
- [ ] **Step 2: Run** the test command. Expected: the four tests FAIL
  (`complete` is not a function).
- [ ] **Step 3: Implement** `complete` in `palette.js`. `validate` stays
  unchanged, so a required role still decides validity. In `Theme.qml`:
  - `palette` uses `P.complete(Mode.colors) ?? normalPalette ?? fallback`
  - `take()` and `parse()` store completed palettes
  - the fade loop covers `P.ROLES.concat(Object.keys(P.OPTIONAL_ROLES))`
  - add `ink` and `highlight` via `blend()`
- [ ] **Step 4: Run** all tests. Expected: PASS (508 + 4).
- [ ] **Step 5: Update** the `Theme` bullet in `docs/core.md` with one
  sentence: optional roles `ink` (black lines; falls back to `base`) and
  `highlight` (a second accent; falls back to `accent`). Then commit:
  `feat(theme): optional ink and highlight colour roles`.

### Task 2: The Spider-Man mode pack

**Files:**
- Modify: `core/ModeDef.qml`, `core/lib/registry.js`, `install.sh`, `tests/install_test.sh`, `tests/tst_registry.qml`
- Create: `modes/spiderman/ModePack.qml`, `modes/spiderman/qmldir` (empty but present), `modes/spiderman/matugen.json`, `tests/tst_spiderman.qml`

**Interfaces:**
- Produces, on `ModeDef` (each `undefined` by default, so it falls back to
  Normal through `M.resolve`; Normal sets each to `null`):
  - `matugen: var`: an absolute path string to a `matugen json` file, or
    `null` for "colours from the wallpaper".
  - `wallpapers: var`: `{ name: string, folder: string /* may start with ~ */, first: string /* file name */ }`
    or `null`.
  - `cursor: var`: `{ theme: string, size: int }` or `null`.
- The Spider-Man pack:
  - `name: "spiderman"`, `displayName: "Spider-Man"`, `lockTheme: ""`
  - `colors`: base `#0f1a33`, surface `#1c3f94`, overlay `#2a4fae`, text
    `#f2f2f2`, subtext `#c9cfdf`, accent `#c8102e`, onAccent `#ffffff`, urgent
    `#ff5a3c`, ink `#0b0b0f`, highlight `#ffd23f`
  - `matugen`: the pack folder's `matugen.json` as a plain path (strip
    `file://` from `Qt.resolvedUrl`, as `Wallpaper.keepScript` does)
  - `wallpapers: { name: "Spider-Man", folder: "~/Pictures/vesta-modes/spider-man", first: "wallhaven-21z7w6.jpg" }`
  - `cursor: { theme: "vesta-spider", size: 24 }`
  - `hyprLua`: border size 3, active border `0xffc8102e`, inactive border
    `0xff0b0b0f`, window rounding 0. **Verify the Lua key for
    `col.active_border` live:** run `hyprctl eval '<lua>'`, then
    `hyprctl getoption general:col.active_border` must show `ffc8102e`, then
    `hyprctl reload`.
  - `choreographies` left unset, falling back to Normal (round 2 adds them).

- [ ] **Step 1: Build `modes/spiderman/matugen.json`.**
  - Start from
    `matugen color hex "#e23636" -m dark --json hex --dry-run`, keeping only
    `.colors`.
  - Set every role's `dark`, `default` and `light` to the dark value. matugen
    needs all three, and the user's templates read `.default` and `.dark`.
  - Then override these roles (the calmer app palette from the spec):

  | role | value |
  |---|---|
  | background, surface, surface_dim, surface_container_lowest | `#0f1a33` |
  | surface_container_low | `#14213f` |
  | surface_container | `#182746` |
  | surface_container_high | `#1e2f55` |
  | surface_container_highest, surface_variant | `#253862` |
  | surface_bright | `#2c406e` |
  | on_surface, on_background | `#f2f2f2` |
  | on_surface_variant | `#c9cfdf` |
  | primary / on_primary / primary_container / on_primary_container | `#e23636` / `#ffffff` / `#8f0c1f` / `#ffdad8` |
  | secondary / on_secondary / secondary_container / on_secondary_container | `#ffd23f` / `#0b0b0f` / `#5c4a00` / `#ffe8a0` |
  | tertiary / on_tertiary / tertiary_container / on_tertiary_container | `#6fa8ff` / `#0b0b0f` / `#1c3f94` / `#dbe6ff` |
  | error / on_error / error_container / on_error_container | `#ff5a3c` / `#0b0b0f` / `#7a1a0a` / `#ffdad2` |
  | outline / outline_variant | `#8a93ad` / `#3a4a78` |
  | shadow, scrim | `#000000` |

  - Check it renders through a scratch template without touching the user's
    files: `matugen -c <scratch cfg.toml> json modes/spiderman/matugen.json -m dark`
    renders `{{ colors.surface.default.hex }}` as `#0f1a33`.
- [ ] **Step 2: Write failing tests:**
  - `tests/tst_spiderman.qml` (reads the JSON over XHR, like `tst_palette`):
    - `test_matugenAllRoles`: every role listed above exists, and each has
      `dark`, `default` and `light` with identical `color` values.
    - `test_matugenOverrides`: `surface` is `#0f1a33`, `primary` is
      `#e23636`, `secondary` is `#ffd23f`.
  - `tests/tst_registry.qml`: `R.ALL_MODES` contains `"spiderman"`.
  - `tests/install_test.sh`: `./install.sh --modes spiderman` installs
    `modes/spiderman/ModePack.qml` and `modes/spiderman/matugen.json`.
- [ ] **Step 3: Run** them. Expected: FAIL.
- [ ] **Step 4: Implement** the `ModeDef` properties (each with a one-line
  comment), Normal's `null`s, the pack, and `"spiderman"` in `ALL_MODES`.
- [ ] **Step 5: Run** all tests and `tests/qmldir_test.sh`. Expected: PASS.
  Include a `tst_spiderman` case, `test_packLoads`, that does
  `Qt.createComponent("../modes/spiderman/ModePack.qml")` and expects
  `Component.Ready`. Don't start a second shell to try the mode; the
  hands-on check is Task 8.
- [ ] **Step 6: Commit:** `feat(modes): Spider-Man mode pack (colours, app palette, borders)`.

### Task 3: Mode profiles in the wallpaper picker

**Files:**
- Modify: `services/lib/wallpaper.js`, `services/WallpaperSettings.qml`, `components/wallpaper/ProfilesBlock.qml`, `components/wallpaper/PickerWindow.qml` (lines ~210, ~260, ~265, ~739), `components/wallpaper/SettingsView.qml` (~168)
- Test: `tests/tst_wallpaper.qml`

**Interfaces:**
- Consumes: `ModeDef.wallpapers` (Task 2), `Mode.defs`, `Mode.current`,
  `Mode.switched`.
- Produces:
  - `W.withModeProfiles(s, modeProfiles, pick, modeProfile) -> s'`
    - `s` is the result of `normalize`.
    - `modeProfiles` is a list of `{ name, folder }`, one per installed mode
      with `wallpapers`.
    - `pick` is the session pick, `""` for none.
    - `modeProfile` is the active mode's profile name, `""` in Normal.
    - It returns a copy where `profiles` gains one entry per mode profile:
      `{ name, folder, settings: <copy of the real active profile's settings>, fixed: true }`.
    - A name clash with a user profile is shown as `"<name> (mode)"`.
    - `activeProfile` is the first of `pick`, `modeProfile`,
      `s.activeProfile` that exists in the combined list.
    - `realActive` is `s.activeProfile`.
  - `WallpaperSettings.s` is now the combined object. `set` and `setMany`
    keep writing `W.normalize(raw)` only, so fixed profiles are never written.
  - `WallpaperSettings.pickProfile(name: string)`:
    - sets the in-memory `sessionPick = name`
    - also writes `activeProfile` when `name` is not a fixed profile, so a
      real pick persists as today
    - `sessionPick` resets to `""` on `Mode.switched`
  - `WallpaperSettings.modeProfileName: string`: the active mode's profile's
    shown name, or `""`.

- [ ] **Step 1: Write failing tests** in `tests/tst_wallpaper.qml`:
  - `test_modeProfilesAppended`: one mode profile is appended with
    `fixed: true` after the user's.
  - `test_modeProfileActiveInMode`: with `modeProfile: "Spider-Man"` and no
    pick, `activeProfile === "Spider-Man"`.
  - `test_pickWinsInMode`: `pick: "Default"` gives `"Default"`.
  - `test_normalKeepsOwnActive`: with no mode, the file's `activeProfile` is
    used.
  - `test_modeProfileNameClash`: a user `Spider-Man` profile plus the mode's
    gives `"Spider-Man (mode)"`, and both are listed.
  - `test_modeProfilesNeverWritten`:
    `W.forDisk(W.applyChange(W.normalize(raw), { style: "x" }))` contains no
    fixed profile.
- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement** `withModeProfiles`. Wire up `WallpaperSettings`:
  - `s` is
    `W.withModeProfiles(W.normalize(raw), modeProfiles, sessionPick, modeProfileName)`.
  - `modeProfiles` comes from `Registry.modes` and `Mode.defs[m].wallpapers`.
  - `activeFolder` reads from the combined list.

  Then update the picker:
  - `PickerWindow` profile picks call `WallpaperSettings.pickProfile(name)`
    instead of `set("activeProfile", …)`.
  - `ProfilesBlock` lists only `!p.fixed` profiles for rename, remove and
    re-folder.
  - `SettingsView`'s "This profile — X" title uses `s.realActive`, because a
    mode profile shares the look settings of the user's active profile. Say
    so in a comment.
- [ ] **Step 4: Run** all tests. Expected: PASS.
- [ ] **Step 5: Update** `docs/components/wallpaper.md` with a "Mode profiles"
  paragraph: what they are, read-only, shown in every mode, opened by default
  in their mode, sharing your active profile's look settings. Then commit:
  `feat(wallpaper): mode wallpaper profiles`.

### Task 4: `modelook.js`, the decisions on a mode switch

**Files:**
- Create: `services/lib/modelook.js`, `tests/tst_modelook.qml`

**Interfaces:**
- Produces (pure; `.pragma library`):
  - `parseState(text) -> State`, where State is
    `{ applied: string, normalWallpaper: string, lastWallpaper: { [mode]: path }, gtkCursorBefore: string /* "" = none saved */ }`.
    Junk or missing fields become defaults (`applied: "normal"`, the rest
    empty).
  - `transition(state, prev, next, defs, now) -> { state: State, actions: Action[] }`
    - `defs[name]` is `{ matugen, wallpapers, cursor }` already resolved
      (`null` where none).
    - `now` is
      `{ wallpaper: string, gtkCursor: string, home: string, userCursor: { theme: string, size: int } }`.
    - The actions, in order:
      - `["matugenJson", path]`
      - `["matugenImage"]`: re-run on the current wallpaper
      - `["wallpaper", path]`
      - `["hyprCursor", theme, size]`
      - `["gtkCursor", theme]`
    - Rules:
      - **Leaving Normal** (`prev === "normal"`): save
        `normalWallpaper = now.wallpaper || state.normalWallpaper` and
        `gtkCursorBefore = now.gtkCursor`.
      - **Entering a mode with `matugen`**: `matugenJson`. With `wallpapers`:
        a `wallpaper` action with `lastWallpaper[next]`, or else
        `expandHome(folder) + "/" + first`. With `cursor`: `hyprCursor` and
        `gtkCursor`.
      - **Arriving in Normal**: a `wallpaper` action with `normalWallpaper`,
        or `matugenImage` when it's `""`. Then `hyprCursor` with
        `now.userCursor`, and `gtkCursor` with `gtkCursorBefore` when it's
        non-empty. Then clear `gtkCursorBefore`.
      - **Mode → mode:** `normalWallpaper` and `gtkCursorBefore` are left as
        they are. If the next mode has no cursor, the user's is restored as
        when arriving in Normal.
      - `state.applied = next`. `prev === next` gives no actions.
  - `recordWallpaper(state, mode, path) -> State`: Normal sets
    `normalWallpaper`; any other mode sets `lastWallpaper[mode]`.
  - `reapply(defs, mode, now) -> Action[]`: only the cursor actions, used
    after a Hyprland reload and at startup when nothing changed. Hyprland
    doesn't keep a `setcursor` across a restart.
  - `gsettingsString(text) -> string`: `"'Adwaita'\n"` becomes `"Adwaita"`.

- [ ] **Step 1: Write failing tests** in `tests/tst_modelook.qml`, with
  `defs = { normal: {matugen:null,wallpapers:null,cursor:null}, spiderman: {matugen:"/m.json", wallpapers:{name:"Spider-Man",folder:"~/sp",first:"a.jpg"}, cursor:{theme:"vesta-spider",size:24}}, debug: {matugen:null,wallpapers:null,cursor:null} }`:
  - `test_parseStateJunk`: `parseState("{oops")` and
    `parseState('{"applied":5,"lastWallpaper":[]}')` both give the defaults.
  - `test_enterFromNormal`: the actions are exactly
    `[["matugenJson","/m.json"],["wallpaper","/h/sp/a.jpg"],["hyprCursor","vesta-spider",24],["gtkCursor","vesta-spider"]]`,
    and the state has `normalWallpaper: "/w/mine.jpg"`,
    `gtkCursorBefore: "catppuccin"` and `applied: "spiderman"`.
  - `test_enterPicksDefaultThenLast`: with `lastWallpaper.spiderman = "/x.png"`
    the wallpaper action uses `/x.png`.
  - `test_leaveToNormal`: the actions are
    `[["wallpaper","/w/mine.jpg"],["hyprCursor","catppuccin-mocha-mauve-cursors",24],["gtkCursor","catppuccin"]]`
    and `gtkCursorBefore` becomes `""`.
  - `test_leaveWithoutNormalWallpaper`: `normalWallpaper ""` gives
    `["matugenImage"]` and no wallpaper action.
  - `test_modeToModeKeepsNormal`: spiderman → debug → normal ends with the
    original `normalWallpaper` and gtk cursor restored, and nothing saved
    from the middle hop.
  - `test_sameModeNoActions`: `transition(s, "spiderman", "spiderman", …)`
    gives no actions.
  - `test_recordWallpaper`: Normal → `normalWallpaper`; spiderman →
    `lastWallpaper.spiderman`.
  - `test_reapplyCursorOnly`: `reapply(defs, "spiderman")` gives only the two
    cursor actions; for `normal`, the user's cursor.
  - `test_gsettingsString`.
- [ ] **Step 2: Run** them. Expected: FAIL (file missing).
- [ ] **Step 3: Implement** `modelook.js`, reusing `expandHome` from
  `wallpaper.js` by importing it the way other libs share code, or a
  three-line copy if a `.pragma library` import isn't practical; say which in
  a comment.
- [ ] **Step 4: Run** all tests. Expected: PASS.
- [ ] **Step 5: Commit:** `feat(modes): decide what a mode switch changes outside Vesta`.

### Task 5: Wallpaper service changes (matugen json, no image colours in fixed modes)

**Files:**
- Modify: `services/lib/wallpaper.js`, `services/Wallpaper.qml`
- Test: `tests/tst_wallpaper.qml`

**Interfaces:**
- Consumes: `ModeDef.matugen`, through a new `Mode.resolved(key: string): var`
  in `core/Mode.qml`. It returns
  `M.resolve(defs, current, key) ?? null`, so a mode that leaves a key unset
  falls back to Normal's. Task 6 uses it too, for `wallpapers` and `cursor`.
  `M.resolve` is already covered in `tst_modes.qml`; add one case there,
  `test_resolveNewKeys`, showing that `debug` (which sets none of the three)
  resolves to Normal's `null`s.
- Produces:
  - `W.matugenArgs(kind, path, scheme) -> string[]`, the argv after
    `matugen`. For `"image"`:
    `["image", path, "-m", scheme, "--source-color-index", "0"]`. For
    `"json"`: `["json", path, "-m", "dark"]` (mode palettes are dark only).
  - `Wallpaper.matugenJson(path: string)`: queued through the same
    one-at-a-time `runMatugen` queue, so an image run can never land after it
    and overwrite it.
  - `Wallpaper.fixedColours: bool`: true while the resolved `matugen` of the
    current mode is a non-empty path. `matugen(still)` and `rematugen()` do
    nothing while it's true.
  - `Wallpaper.ready: bool`: true after the first `readCurrent` finishes.
    `ModeLook` waits for it.
- [ ] **Step 1: Write failing tests:** `test_matugenArgsImage` and
  `test_matugenArgsJson` in `tst_wallpaper.qml`.
- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement.** `runMatugen` takes the argv list from
  `matugenArgs`; keep `nice -n 19` and the `command -v matugen` guard. For an
  image run keep the `[ -e "$1" ]` check on the still.
- [ ] **Step 4: Run** all tests. Expected: PASS.
- [ ] **Step 5: Commit:** `feat(wallpaper): fixed mode colours through matugen json`.

### Task 6: The `ModeLook` service

**Files:**
- Create: `services/ModeLook.qml` (register it in `services/qmldir` if
  singletons are listed there; check how `Wallpaper` is registered)
- Modify: `shell.qml` (add `readonly property var modeLook: ModeLook` next to
  `hypr`, with the same comment reason), `docs/core.md`

**Interfaces:**
- Consumes: `modelook.js` (Task 4), `Wallpaper.set/matugenJson/rematugen/ready/current/done` (Task 5), `Mode.switched/ready/current/defs`, `Hyprland.rawEvent` (`configreloaded`).
- Produces: nothing other files call. It runs on its own.

What it does:
- **State:** `Paths.stateDir + "/mode-look.json"` via `FileView`
  (`blockLoading: true`, `printErrors: false`), parsed with `parseState`, and
  written back after every change.
- **`now`:**
  - `wallpaper`: `Wallpaper.current`
  - `gtkCursor`: read at startup and before each switch from Normal, with
    `gsettings get org.gnome.desktop.interface cursor-theme` parsed by
    `gsettingsString`
  - `userCursor`: theme from `XCURSOR_THEME` (else `HYPRCURSOR_THEME`, else
    `"Adwaita"`), size from `XCURSOR_SIZE` (else 24)
  - `home`: `HOME`
- **Startup**, once `Mode.ready`, the state file and `Wallpaper.ready` are all
  in:
  - If `state.applied !== Mode.current`, run
    `transition(state, state.applied, Mode.current, …)`. This is the crash
    and restart recovery.
  - Otherwise run `reapply`.
- **`Mode.switched(prev, next)`:** read gsettings (when `prev` is Normal),
  then `transition`.
- **`Wallpaper.done(path)`:** `recordWallpaper(state, Mode.current, path)`.
- **`configreloaded`:** `reapply`.
- **Running the actions, in order:**
  - `matugenJson` → `Wallpaper.matugenJson(path)`
  - `matugenImage` → `Wallpaper.rematugen()`
  - `wallpaper` → `Wallpaper.set(path, "")`
  - `hyprCursor` → `hyprctl setcursor <theme> <size>`
  - `gtkCursor` →
    `gsettings set org.gnome.desktop.interface cursor-theme <theme>`
  - Processes run one at a time. Failures are logged with `console.warn` and
    never fatal.
  - **Order matters:** the mode's `matugenJson` is queued before the
    wallpaper set, and `Wallpaper.fixedColours` already reflects the new mode
    when `switched` fires (`Mode.current` changed first). Say so in a comment.

- [ ] **Step 1: Implement** `ModeLook.qml`, keeping it under ~150 lines.
  Decisions belong in `modelook.js`; if one creeps in here, move it and test
  it.
- [ ] **Step 2: Run** all tests and `tests/qmldir_test.sh`. Expected: PASS.
- [ ] **Step 3: Update `docs/core.md`:**
  - a "Mode look" subsection under Hyprland: what a switch changes outside
    Vesta, the state file, crash recovery, cursor re-apply
  - the three new `ModeDef` rows in the "A mode pack" table
- [ ] **Step 4: Commit:** `feat(modes): ModeLook applies and restores a mode's wallpaper, app colours and cursor`.

### Task 7: The `vesta-spider` cursor theme

**Files:**
- Create: `modes/spiderman/cursor/src/*.svg` (sources),
  `modes/spiderman/cursor/build.sh`, and the built theme
  `modes/spiderman/cursor/vesta-spider/` containing `index.theme`,
  `cursors/` (XCursor) and `hyprcursors/` + `manifest.hl` (hyprcursor)
- Modify: `install.sh`, `tests/install_test.sh`

**Interfaces:**
- Produces: a theme named `vesta-spider` usable by both `hyprctl setcursor`
  and GTK. `index.theme` has `Inherits=Adwaita`, so shapes not drawn fall back
  to Adwaita.

- [ ] **Step 1: Draw the SVGs** (original art, no logos):
  - **The look:** comic ink. A red `#c8102e` fill, a ~2 px black `#0b0b0f`
    outline and a small white highlight. A faint web-line pattern on the
    larger shapes is allowed.
  - **Shapes:** `default`, `pointer`, `text`, `wait`, `progress`,
    `crosshair`, `not-allowed`, `grab`, `grabbing`, `move`, `help`,
    `ns-resize`, `ew-resize`, `nesw-resize`, `nwse-resize`, `col-resize`,
    `row-resize`.
  - Give each an explicit hotspot (in `build.sh`).
  - Add the usual X11 alias names as symlinks in `cursors/`, e.g.
    `left_ptr` → `default` and `hand2` → `pointer`.
- [ ] **Step 2: Write `build.sh`.**
  - It renders the SVGs with `rsvg-convert` at 24, 32, 48 and 64 px.
  - It builds the XCursor files with
    `uv run --with clickgen` (or `xcursorgen` if installed; say which).
  - It builds the hyprcursor version with
    `hyprcursor-util --create` (hyprcursor takes the SVGs directly).
  - The built output is committed, so installing needs none of these tools.
- [ ] **Step 3: Show the user.** Render a preview sheet (all shapes at 48 px,
  on a light and a dark strip) into the scratchpad and open it. **Wait for
  the user's OK before committing.** The user approves visuals.
- [ ] **Step 4: Write a failing install test.** With
  `XDG_DATA_HOME=$(mktemp -d)`, `./install.sh --modes spiderman --dest … --no-deps`
  puts `$XDG_DATA_HOME/icons/vesta-spider/index.theme` in place, and
  `--modes normal` does not.
- [ ] **Step 5: Implement in `install.sh`.** For each installed mode with
  `modes/<m>/cursor/*/index.theme`, copy that theme folder to
  `${XDG_DATA_HOME:-$HOME/.local/share}/icons/`, replacing any previous copy.
  The built files also install with the mode folder, which is harmless. Print
  the line `cursor theme: vesta-spider`.
- [ ] **Step 6: Run** all tests. Expected: PASS. Then commit:
  `feat(spiderman): vesta-spider cursor theme`.

### Task 8: Install and hands-on check

**Files:**
- Create: `docs/modes/spiderman.md` (what the mode changes, where its
  wallpapers live, how to add more, what round 1 does not change yet)

- [ ] **Step 1: Run** the full test command, `tests/qmldir_test.sh` and
  `tests/install_test.sh`. Expected: all pass.
- [ ] **Step 2: Install live** with `./install.sh --no-deps --modes spiderman`
  (all components; see project memory "Install all components"). Restart
  Vesta: `qs -c vesta kill`, start it again the way it runs now, then
  `pgrep -af "qs -c vesta"` must show exactly one instance.
- [ ] **Step 3: Ask the user to switch modes and check.** The user runs
  `qs -c vesta ipc call mode set spiderman` and then
  `qs -c vesta ipc call mode set normal`. In the mode, they check:
  - the dusk wallpaper
  - kitty, a GTK app and yazi in navy, red and yellow
  - red and black borders with square corners
  - the vesta-spider cursor over Hyprland and over a GTK app
  - the picker opening on "Spider-Man"
  - setting a Default wallpaper keeps the Spidey colours

  Back in Normal, they check that their own wallpaper, colours, borders and
  cursor are all back. Read `~/.local/state/vesta/mode-look.json` for the
  recorded values.
- [ ] **Step 4: Check crash recovery (the user runs it):**
  - Set Spider-Man, then `qs -c vesta kill`, then edit
    `~/.config/vesta/settings.json` `mode` to `"normal"`, then start Vesta.
  - Everything should be restored.
- [ ] **Step 5: Commit** the docs: `docs(spiderman): round 1 guide`. Update
  project memory with the round's state.

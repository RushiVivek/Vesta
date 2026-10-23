# Foundation + Bar Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The shell's foundation (component/mode registry, settings, palettes, mode system with fallback-to-Normal, Hyprland + Darwan hookup, installer) plus the first real component, the bar, running on all monitors.

**Architecture:** One Quickshell config. `core/` holds singletons (Settings, Theme, Mode, Hypr) and pure JS logic in `core/lib/*.js` (unit-tested with `qmltestrunner`). `services/` holds thin system singletons. `modes/<name>/` are mode packs; `components/<name>/` are standalone components loaded by `shell.qml` only if installed. Components wrap their moving parts in `ModeSurface`, which asks the active mode for a choreography and falls back to Normal's.

**Tech Stack:** Quickshell 0.3.2 (QML, Qt 6.12), Hyprland 0.56 with Lua config (`hyprctl eval`), bash for install, `qmltestrunner` + `qmllint` (`/usr/bin`).

**Spec:** `docs/superpowers/specs/2026-10-23-multimode-shell-design.md`

This is plan 1 of stage 1. Later plans (one each): notifications + OSD, launcher, quick-settings + settings, overview, phone UI, wallpaper picker (+ matugen palette), Rei Darwan theme (in the Darwan repo).

## Global Constraints
- Input never waits for animation: choreographies animate only visual properties (`opacity`, `scale`, `x/y` offsets via transforms); never toggle `enabled`, focus, or block input mid-animation. An item becomes `visible: false` only after its hide animation ends.
- The shell never writes files under `~/.config/hypr`. Hyprland changes go through `hyprctl eval '<lua>'` and `hyprctl reload` only.
- Anything a mode doesn't define falls back to Normal. Normal is always installed.
- Small files, one job each. Comments explain *why*, not *what*. No QML file over ~200 lines.
- Each component has a guide at `docs/components/<name>.md` (what it does, services used, how a mode hooks in).
- Repo ships only original art. `art-local/` is gitignored for user-found images.
- Quickshell config name / IPC: run as `qs -p <repo>`; installed copy lives at `~/.config/quickshell/shells`, run as `qs -c shells`.
- **Review before every commit (user rule):** every "Commit" step is preceded by a review of the staged diff against the task's interfaces and these constraints; fix findings first, then commit.
- Settings file: `~/.config/shells/settings.json`. Wallpaper palette file (written by a later plan): `~/.cache/shells/palette.json`.

## Review Focus
1. `settings.json` names a mode that isn't installed (or was deleted) → shell starts in Normal, does not crash. Test: `tst_modes.qml::test_unknownModeFallsBackToNormal`.
2. `installed.json` lists modes without `normal`, or unknown names → Normal is still loaded, unknown names ignored. Test: `tst_registry.qml::test_normalAlwaysSelected`, `test_unknownNamesDropped`.
3. Wallpaper palette file missing, half-written, or missing roles → Theme uses `catppuccin-mocha`, no blank colors. Test: `tst_palette.qml::test_missingRoleRejected`, `test_garbageRejected`.
4. Machine with no battery (this desktop has 3 monitors, likely no battery) → battery indicator hidden, not "0%". Covered in Task 6 step "battery hidden" smoke check.
5. Switching back to Normal after a mode changed Hyprland animations → user's own `animations.lua` values are back (via `hyprctl reload`), and a later `configreloaded` doesn't loop reloads. Test: `tst_modes.qml::test_hyprActions*`.

---

### Task 1: Repo skeleton, registry, test + smoke harness

**Files:**
- Create: `.gitignore` (`installed.json`, `art-local/`, `.cache/`, `.state/`)
- Create: `core/lib/registry.js`
- Create: `shell.qml`, `core/Registry.qml`
- Create: `tests/tst_registry.qml`, `scripts/test.sh`, `scripts/smoke.sh`

**Interfaces:**
- Produces: `registry.js`: `ALL_COMPONENTS: string[]` (= `[]` now; Task 6 makes it `["bar"]`), `ALL_MODES: string[]` (= `["normal", "debug"]`), `select(all: string[], wanted: string[]|undefined, required: string[]) -> string[]` (keeps `all` order; `wanted` undefined → all; always includes `required`; drops unknown).
- Produces: `Registry` singleton (`core/Registry.qml`): `components: string[]`, `modes: string[]`, read from `installed.json` at shell root via `FileView`+`JsonAdapter`; absent file → everything (`modes` excludes `debug` only when an installed.json exists and doesn't list it — i.e. pure `select` semantics).
- Produces: `scripts/test.sh` runs `qmltestrunner -input tests/`; `scripts/smoke.sh` runs `timeout 6 qs -p "$REPO"`, captures log, exits 1 if it matches `ERROR|TypeError|ReferenceError|is not defined|Cannot (assign|read)`.

- [ ] **Step 1:** `git init` in `~/Scripts/Others/shells`, add `.gitignore`.
- [ ] **Step 2: Write failing test** `tests/tst_registry.qml` (`TestCase`, `import "../core/lib/registry.js" as R`):
  - `test_absentMeansAll`: `R.select(["a","b"], undefined, ["a"])` → `["a","b"]`
  - `test_normalAlwaysSelected`: `R.select(["normal","x"], ["x"], ["normal"])` → `["normal","x"]`
  - `test_unknownNamesDropped`: `R.select(["normal","x"], ["x","nope"], ["normal"])` → `["normal","x"]`
  - `test_keepsCanonicalOrder`: `R.select(["a","b","c"], ["c","a"], [])` → `["a","c"]`
- [ ] **Step 3:** `scripts/test.sh` → FAIL (registry.js missing).
- [ ] **Step 4:** Implement `registry.js` (`.pragma library`), `Registry.qml`, and `shell.qml` (`ShellRoot`, `//@ pragma UseQApplication`; one `LazyLoader { active: true; source: "components/<name>/Main.qml" }` per entry of `Registry.components`, via `Variants`/`Instantiator`). No components exist yet, so `ALL_COMPONENTS` is `[]` until Task 6 — set it to `["bar"]` in Task 6.
- [ ] **Step 5:** `scripts/test.sh` → PASS; `scripts/smoke.sh` → exit 0.
- [ ] **Step 6:** Commit `feat: repo skeleton, registry, test and smoke scripts`.

### Task 2: Palettes, Settings, Theme

**Files:**
- Create: `palettes/catppuccin-{mocha,macchiato,frappe,latte}.json`
- Create: `palettes/{gruvbox-dark,gruvbox-light,monokai,nord,dracula,tokyo-night,rose-pine,everforest-dark}.json`
- Create: `core/lib/palette.js`, `core/Settings.qml`, `core/Theme.qml`, `core/Paths.qml`
- Test: `tests/tst_palette.qml`

**Interfaces:**
- Produces: palette JSON shape (exact roles): `{ "base", "surface", "overlay", "text", "subtext", "accent", "onAccent", "urgent" }`, all `"#rrggbb"`. Catppuccin values: base/surface/overlay = `base`/`surface0`/`surface1`, text/subtext = `text`/`subtext0`, accent = `mauve`, onAccent = `crust`, urgent = `red` from the official Catppuccin palette of each flavor. Other presets use their official palettes the same way (base = main background, surface/overlay = next two lighter backgrounds, text/subtext = main/dimmed foreground, urgent = red, onAccent = base); accent: gruvbox `orange`, monokai (classic) `#a6e22e`, nord `nord8`, dracula `purple`, tokyo-night (night) `blue`, rose-pine (main) `iris`, everforest-dark (medium) `green`.
- Produces: `palette.js`: `ROLES: string[]`, `validate(obj) -> object|null` (null unless every role present and matches `/^#[0-9a-fA-F]{6}$/`).
- Produces: `Paths` singleton: `configDir` (`~/.config/shells`), `cacheDir` (`~/.cache/shells`), `shellDir`.
- Produces: `Settings` singleton (FileView + JsonAdapter on `Paths.configDir + "/settings.json"`, created with defaults if missing, live-reloads on external edit): `mode: string` (default `"normal"`), `normalPalette: string` (default `"wallpaper"`; else a preset name).
- Produces: `Theme` singleton: one `color` property per role (`Theme.base`, `Theme.accent`, …), plus `fontFamily` (default `"Inter"`), `radius: 10`, `spacing: 8`. Source: if active mode's `colors` is non-null → that; else Normal palette = `~/.cache/shells/palette.json` when `normalPalette == "wallpaper"`, else `palettes/<preset>.json`; any invalid/missing → `catppuccin-mocha`.

- [ ] **Step 1: Failing test** `tests/tst_palette.qml`:
  - `test_validAccepted`: full mocha object → `validate` returns object with `accent === "#cba6f7"`
  - `test_missingRoleRejected`: mocha minus `urgent` → `null`
  - `test_garbageRejected`: `validate(null)`, `validate("x")`, `{…accent:"purple"}` → all `null`
  - `test_presetsValid`: each file in `palettes/` loaded via `XMLHttpRequest` (file://) and `validate` → non-null
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement `palette.js`, the four preset files, `Paths`, `Settings`, `Theme` (Theme reads mode colors through `Mode` — until Task 3 exists, read only Normal palette; Task 3 adds the mode branch).
- [ ] **Step 4:** `scripts/test.sh` PASS; `scripts/smoke.sh` exit 0; `~/.config/shells/settings.json` exists with defaults after smoke run.
- [ ] **Step 5:** Commit `feat: palettes, settings and theme`.

### Task 3: Mode system (ModeDef, Choreography, ModeSurface, Mode, IPC) + Normal and debug modes

**Files:**
- Create: `core/lib/modes.js`, `core/ModeDef.qml`, `core/Choreography.qml`, `core/ModeSurface.qml`, `core/Mode.qml`, `core/Ipc.qml`
- Create: `modes/normal/Mode.qml`, `modes/normal/FadeSlide.qml`
- Create: `modes/debug/Mode.qml` (test-only mode; not installed unless named)
- Modify: `core/Theme.qml` (mode colors branch), `shell.qml` (instantiate `Ipc`)
- Create: `docs/core.md`
- Test: `tests/tst_modes.qml`

**Interfaces:**
- Produces: `ModeDef` (QtObject base for every `modes/<name>/Mode.qml`): `name: string`, `displayName: string`, `colors: var` (palette object or `null`), `choreographies: var` (map kind → `Component` whose root is a `Choreography`; missing kinds fall back), `hyprLua: string` (Lua run via `hyprctl eval` on activation; `""` = use the user's own config), `lockTheme: string` (Darwan theme id; `""` = leave Darwan alone).
- Produces: `Choreography` (Item base): `target: Item`, `shown: bool`, `anchorItem: Item` (may be null). Contract: animates `target`'s visual props only; sets `target.visible` false only after hide finishes.
- Produces: `ModeSurface` (Item, used by components): `kind: string` (stage-1 kinds: `"bar"`, `"panel"`, `"popup"`), `shown: bool`, `anchorItem: Item`, `default property alias content`. Loads `Mode.choreography(kind)` and binds `target`/`shown`/`anchorItem`.
- Produces: `modes.js`: `resolve(defs: {name: def}, current: string, key: string, kind?: string) -> any` (for `choreographies` looks up `kind` inside; returns Normal's value if current missing/undefined); `effectiveMode(installed: string[], wanted: string) -> string` (`wanted` if installed else `"normal"`); `hyprActions(prevLua: string, nextLua: string, reason: "switch"|"configreloaded") -> string[][]` — returns list of actions: `["eval", lua]` or `["reload"]`.
  Rules: `switch` to non-empty → `[["eval", next]]`; `switch` from non-empty to empty → `[["reload"]]`; `switch` empty→empty → `[]`; `configreloaded` with non-empty current → `[["eval", next]]`; `configreloaded` with empty → `[]` (never reload in response to a reload).
- Produces: `Mode` singleton: `current: string` (= `effectiveMode(Registry.modes, Settings.mode)`), `def: ModeDef`, `set(name: string): bool` (writes `Settings.mode`; false if not installed), `choreography(kind) -> Component`, `colors -> var`, signal `switched(prev: string, next: string)`. Instantiates installed defs from `modes/<name>/Mode.qml`.
- Produces: IPC target `mode`: `set(name: string): string` (returns new current), `get(): string`, `list(): string` (comma-joined installed).
- Normal: `colors: null` (use Normal palette), `hyprLua: ""`, `lockTheme: ""` (Rei plan fills this), choreographies for `bar`, `panel`, `popup` all `FadeSlide` (opacity 0→1 + 8 px slide from `anchorItem` side, 160 ms `Easing.OutCubic`; hide 120 ms `InCubic`).
- Debug: `colors` = an obviously different palette (e.g. latte with accent `#ff0000`), `hyprLua: 'hl.animation({ leaf = "workspaces", enabled = true, speed = 15, bezier = "default" })'`, no choreographies (proves fallback).

- [ ] **Step 1: Failing test** `tests/tst_modes.qml` (pure JS, defs as plain objects):
  - `test_resolveFromCurrent`: `resolve({normal:{colors:null}, debug:{colors:{a:1}}}, "debug", "colors")` → `{a:1}`
  - `test_resolveFallsBackForMissingKind`: debug has `choreographies:{}`, normal has `{panel:"N"}` → `resolve(defs,"debug","choreographies","panel") === "N"`
  - `test_unknownModeFallsBackToNormal`: `effectiveMode(["normal"], "spiderman") === "normal"`
  - `test_hyprActionsSwitchToLua`: `hyprActions("", "X", "switch")` → `[["eval","X"]]`
  - `test_hyprActionsBackToNormalReloads`: `hyprActions("X", "", "switch")` → `[["reload"]]`
  - `test_hyprActionsReloadNoLoop`: `hyprActions("", "", "configreloaded")` → `[]`; `hyprActions("X","X","configreloaded")` → `[["eval","X"]]`
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement `modes.js`, `ModeDef`, `Choreography`, `ModeSurface`, `Mode`, `Ipc`, Normal + debug modes; wire Theme's mode-colors branch.
- [ ] **Step 4:** `scripts/test.sh` PASS; `scripts/smoke.sh` exit 0.
- [ ] **Step 5: IPC check.** Start `qs -p . &`; `qs -p . ipc call mode list` → `normal,debug`; `set debug` → `debug`; `get` → `debug`; `cat ~/.config/shells/settings.json` shows `"mode": "debug"`; `set nope` → `debug` unchanged; `set normal`; kill.
- [ ] **Step 6:** Write `docs/core.md`: the three layers, how a mode pack is laid out, the Choreography contract (input-never-waits), fallback rule.
- [ ] **Step 7:** Commit `feat: mode system with normal fallback and IPC`.

### Task 4: Hypr service — apply mode Lua, restore on Normal, Darwan lock theme

**Files:**
- Create: `core/Hypr.qml`
- Modify: `shell.qml` (ensure `Hypr` is instantiated at startup)

**Interfaces:**
- Consumes: `Mode.switched(prev, next)`, `Mode.def.hyprLua`, `Mode.def.lockTheme`, `modes.js hyprActions`.
- Produces: `Hypr` singleton: `dispatch(lua: string)` (`Hyprland.dispatch`), `evalLua(lua: string)` (`hyprctl eval`), `reload()` (`hyprctl reload`); listens to `Hyprland.rawEvent` for `name === "configreloaded"`; on startup applies current mode as a `"configreloaded"`-style apply (eval if non-empty, never reload). On every switch: runs `hyprActions` result; if `next.lockTheme !== ""` and `darwan` is on PATH, runs `darwan set lock.theme <id>`; logs (not crashes) on non-zero exit.

- [ ] **Step 1:** Implement `Hypr.qml` using `Quickshell.Io.Process` for `hyprctl`/`darwan` with stderr captured to `console.warn`.
- [ ] **Step 2:** `scripts/smoke.sh` exit 0.
- [ ] **Step 3: Manual check.** With shell running: `hyprctl animations | grep -A3 workspaces` (note speed 5). `ipc call mode set debug` → speed 15 and workspace switching is visibly slow. `hyprctl reload` → still 15 (re-applied). `ipc call mode set normal` → back to 5, and no reload loop (log shows exactly one reload).
- [ ] **Step 4:** Add a "Hyprland" section to `docs/core.md` (why eval+reload instead of editing files).
- [ ] **Step 5:** Commit `feat: apply mode hyprland config live, restore on normal`.

### Task 5: Shared services for the bar

**Files:**
- Create: `services/Audio.qml`, `services/Battery.qml`, `services/Network.qml`, `services/Media.qml`, `services/Workspaces.qml`

**Interfaces (all singletons, read-only props unless noted):**
- `Audio`: `volume: real` (0–1, default sink), `muted: bool`, `setVolume(v: real)`, `toggleMute()`. Uses `Quickshell.Services.Pipewire` with a `PwObjectTracker` on the default sink.
- `Battery`: `present: bool` (UPower displayDevice `isLaptopBattery`), `percent: int`, `charging: bool`.
- `Network`: `kind: "wifi"|"wired"|"none"`, `name: string` (SSID or ""), `strength: int` (0–100, wifi only). Uses `Quickshell.Networking`.
- `Media`: `player` (first playing `Mpris` player, else first), `title`, `artist`, `playing: bool`, `togglePlaying()`, `next()`, `previous()`.
- `Workspaces`: `forMonitor(name: string) -> list` of `{ id, focused, occupied }` for normal (non-special) workspaces on that monitor; `focus(id: int)` via `Hypr.dispatch("hl.dsp.focus({ workspace = " + id + " })")`.

- [ ] **Step 1:** Implement the five services.
- [ ] **Step 2:** `scripts/smoke.sh` exit 0, and `qmllint services/*.qml` reports no errors.
- [ ] **Step 3:** Commit `feat: audio, battery, network, media, workspace services`.

### Task 6: The bar

**Files:**
- Create: `components/bar/Main.qml` (`Variants` over `Quickshell.screens` → `Bar`), `Bar.qml` (`PanelWindow`, top, exclusive zone, height 36), `Workspaces.qml`, `Clock.qml`, `MediaChip.qml`, `Tray.qml`, `Indicators.qml` (network, volume, battery)
- Create: `components/bar/deps` (pacman names, one per line: `quickshell`, `upower`, `networkmanager`, `pipewire`)
- Create: `docs/components/bar.md`
- Modify: `core/lib/registry.js` (`ALL_COMPONENTS = ["bar"]`)

**Interfaces:**
- Consumes: Task 5 services, `Theme`, `ModeSurface` (kind `"bar"` wraps the bar's content row).
- Layout: left = workspaces of *this* monitor (click focuses); center = clock (`HH:mm`, `SystemClock` minutes precision) + media chip (title — artist, click toggles play, hidden when no player); right = tray (`SystemTray`, left-click activate, right-click menu), network icon, volume (scroll ±5 %, click mute), battery (hidden when `!Battery.present`).
- All colors from `Theme`; no hard-coded colors.

- [ ] **Step 1:** Implement the files; set `ALL_COMPONENTS`.
- [ ] **Step 2:** `scripts/test.sh` PASS, `scripts/smoke.sh` exit 0.
- [ ] **Step 3: Manual check (all must hold):** bar on all 3 monitors; each shows only its own workspaces; clicking a workspace focuses it; volume scroll changes `wpctl get-volume @DEFAULT_AUDIO_SINK@`; battery hidden on this desktop; media chip appears while fooyin plays; `ipc call mode set debug` recolors the bar live and back with `normal`; editing `normalPalette` in settings.json to `"catppuccin-latte"` recolors live.
- [ ] **Step 4:** Write `docs/components/bar.md`.
- [ ] **Step 5:** Commit `feat: bar component`.

### Task 7: Installer

**Files:**
- Create: `install.sh`, `tests/install_test.sh`
- Modify: `scripts/test.sh` (also run `tests/install_test.sh`)

**Interfaces:**
- `./install.sh [--components a,b] [--modes x,y] [--dest DIR] [--no-deps]`. Defaults: all components, modes = all except `debug`, dest `~/.config/quickshell/shells`. Copies `shell.qml`, `core/`, `services/`, `palettes/`, chosen `components/<c>/`, `modes/normal/` + chosen modes; writes `DEST/installed.json` `{ "components": [...], "modes": [...] }` (normal always included). Unknown name → error message listing valid names, exit 2, nothing copied. Unless `--no-deps`: union of chosen components' `deps` files, `pacman -Q` to find missing, then `sudo pacman -S --needed <missing>` (skipped when none missing).

- [ ] **Step 1: Failing test** `tests/install_test.sh` (temp dest, `--no-deps`):
  - `--components bar --modes normal` → `DEST/components/bar/Main.qml` exists, `DEST/modes/debug` absent, `installed.json` = `{"components":["bar"],"modes":["normal"]}`
  - `--modes debug` → installed.json modes = `["normal","debug"]`
  - `--components nope` → exit 2 and DEST empty
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement `install.sh` (`set -euo pipefail`).
- [ ] **Step 4:** Test PASS; then real `./install.sh --components bar --no-deps --dest "$(mktemp -d)"` and `qs -p <that dir>` shows the bar.
- [ ] **Step 5:** Add an "Install" section to `README.md` (create it: one paragraph what this is, install usage, `qs -c shells`).
- [ ] **Step 6:** Commit `feat: component-selective installer`.

## Done when
`scripts/test.sh` passes, `scripts/smoke.sh` passes, the Task 6 manual checklist holds, and the user can daily-drive the bar from an installed copy (`qs -c shells` added to their autostart by them).

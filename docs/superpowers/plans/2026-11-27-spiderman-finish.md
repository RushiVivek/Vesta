# Spider-Man last round (entrances and thwip) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In Spider-Man mode the app grid, centre phone and wallpaper picker get web entrances, and a subtle thwip plays on keyboard swings and those entrances, with a Mode sounds setting.

**Architecture:** A core `Sounds` singleton plays a mode's named sounds with `pw-play` (guarded by a pure `core/lib/sounds.js`). Three new Spider-Man choreographies (kinds `appgrid`, `picker`, `phone`) share a pack-local base that also handles a plain path chosen by the surface's `reason` ("swap", "dock", "shot"). The launcher and phone services set those reasons.

**Tech Stack:** QML / Quickshell, Qt Quick animations, `pw-play` (PipeWire), qmltestrunner (`scripts/test.sh`).

**Spec:** `docs/superpowers/specs/2026-11-27-spiderman-finish-design.md`

## Global Constraints

- Branch `spiderman-finish`; merge to main only with `git merge --no-ff`.
- Review the staged diff before every commit; stage only this task's files.
- Sound files never enter git: they live in `~/.local/share/vesta/sounds/<mode>/` (`Paths.dataDir + "/sounds/" + mode`).
- Missing sound file, sounds off, or output muted → silent, no error, nothing else changes.
- Thwip cooldown: 1500 ms across all thwips. Default `modeSounds: true`, `modeSoundVolume: 0.5`.
- Thwip only on: a keyboard swing's (non-quick) web shot, and the three entrances when they open with the full motion. Never on exits, panels, bubbles, OSD, swap/dock/shot paths.
- Choreography contract (`core/Choreography.qml`): animate only looks; `target` visible from the start of showing, invisible only after hiding finishes; every duration divided by `speed`; never touch focus/`enabled`.
- Under Reduce motion no choreography loads (existing `ModeSurface` behaviour); nothing new to do.
- Normal mode unchanged.
- Python via `uv`; live checks: restart Vesta cleanly (`setsid -f qs -c vesta -d` after killing old pids; check `pgrep -af 'quickshell|^qs '`). Never inject keys while the lock screen runs or into the user's windows.

## Review Focus

1. **Mode switch mid-entrance** (Spider-Man → Normal while the grid is slamming in): Normal's FadeSlide only resets opacity and y, so the target must not be left scaled/rotated. Each entrance resets `scale`, `rotation` and its own transforms on `target`/`body` in `Component.onDestruction` and in `onTargetChanged`. Test in Task 5 (`test_destroyMidEntranceResets`).
2. **Close during the entrance / reopen during the exit**: ends in the state of the last `shown`. Test in Task 5 (`test_reverseMidway`), reused by Tasks 6–7.
3. **Volume setting garbage** (NaN, <0, >1 in settings.json): clamped to 0..1, NaN → 0.5. Test in Task 1.
4. **No default output device** (sink null): not treated as muted; `pw-play` just runs (and fails quietly). Test in Task 1 (`muted: false` when unknown is the caller's job; guard takes a bool).
5. **Tab flipping while the grid's entrance is mid-play**: the swap path takes over and the grid ends upright, unscaled, opaque. Test in Task 5 (`test_swapMidEntrance`).

---

### Task 1: Sound player in core

**Files:**
- Create: `core/lib/sounds.js`, `core/Sounds.qml`, `tests/tst_sounds.qml`, `tests/stubs/qs/core/Sounds.qml`
- Modify: `core/ModeDef.qml` (add `sounds`), `core/Settings.qml` (two keys + aliases), `tests/stubs/qs/core/Settings.qml`, `tests/stubs/qs/core/qmldir`, `modes/spiderman/ModePack.qml`, `docs/core.md`

**Interfaces:**
- Produces: `Sounds.play(name: string)` (singleton in `qs.core`); `Settings.modeSounds: bool`, `Settings.modeSoundVolume: real`; `ModeDef.sounds: var` (`{ name: fileName }`, undefined = Normal's = none).
- Produces (pure, `core/lib/sounds.js`): `command(o) → array` where `o = { file, enabled, muted, volume, now, last, cooldownMs }`; returns `["pw-play", "--volume=" + v, file]` or `[]`. `volume(v) → real` clamps.

- [ ] **Step 1: Write the failing tests** in `tests/tst_sounds.qml` (`import "../core/lib/sounds.js" as S`):
  - `test_plays`: `S.command({ file: "/x/thwip.ogg", enabled: true, muted: false, volume: 0.5, now: 10000, last: 0, cooldownMs: 1500 })` → `["pw-play", "--volume=0.5", "/x/thwip.ogg"]`
  - `test_off`: same with `enabled: false` → `[]`
  - `test_muted`: `muted: true` → `[]`
  - `test_noFile`: `file: ""` → `[]`
  - `test_cooldown`: `now: 1400, last: 0` → `[]`; `now: 1500, last: 0` → plays
  - `test_volumeClamp`: `S.volume(NaN) === 0.5`, `S.volume(-1) === 0`, `S.volume(3) === 1`, `S.volume("0.25") === 0.25`; `volume: 0` → `[]` (nothing to hear)
- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "Sounds|Totals"` → FAIL (file missing).
- [ ] **Step 3: Implement** `core/lib/sounds.js` (`.pragma library`; `command`, `volume`).
- [ ] **Step 4: Implement** `core/Sounds.qml` (`pragma Singleton`, `Singleton` from Quickshell): `play(name)` resolves `Mode.resolved("sounds")?.[name]`, builds `file = Paths.dataDir + "/sounds/" + Mode.current + "/" + fileName` (or "" when unnamed), reads mute from `Pipewire.defaultAudioSink?.audio?.muted ?? false` (with its own `PwObjectTracker` on the sink), calls `S.command`, and when non-empty sets `last = now` and runs `Quickshell.execDetached(cmd)`. Add `sounds` to `ModeDef` (comment like its neighbours), `modeSounds`/`modeSoundVolume` to `Settings` (adapter + alias), the same two to the Settings stub, and a stub `Sounds` singleton (`function play(name) { played.push(name) }`, `property var played: []`) registered in the stub qmldir. Spider-Man pack: `sounds: ({ thwip: "thwip.ogg" })`. Document `Sounds` and `ModeDef.sounds` in `docs/core.md`.
- [ ] **Step 5: Run** `scripts/test.sh 2>&1 | grep -E "Sounds|Totals|FAIL"` → Sounds PASS, no FAIL.
- [ ] **Step 6: Commit** `feat(core): Sounds plays a mode's named sounds with pw-play`.

### Task 2: Mode sounds row in Settings

**Files:**
- Modify: `components/settings/LookPage.qml`, `docs/components/settings.md` (drop the deferred line ~180, describe the row)
- Test: `tests/tst_settingspages.qml` only if it enumerates Look rows (check; otherwise none)

**Interfaces:**
- Consumes: `Settings.modeSounds`, `Settings.modeSoundVolume`, `Mode.resolved("sounds")` (Task 1).

- [ ] **Step 1: Add** after the Motion section a `Section { title: "Sounds" }`, a `SwitchRow` "Mode sounds" (`checked: Settings.modeSounds`), and a `NumberRow` "Volume" (0–100, step 10, suffix " %", value from `modeSoundVolume` clamped like `figureChance`; `enabled: Settings.modeSounds`). All three `visible` only when `Object.keys(Mode.resolved("sounds") ?? {}).length > 0` (same pattern as the Figure rows).
- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "Totals|FAIL"` → no FAIL.
- [ ] **Step 3: Live check:** restart Vesta, `qs -c vesta ipc call settings open` (or the existing IPC), Look page in Spider-Man shows the rows; Normal does not.
- [ ] **Step 4: Commit** `feat(settings): Mode sounds switch and volume`.

### Task 3: Thwip on the keyboard swing

**Files:**
- Modify: `modes/spiderman/moves/WebShot.qml` (word gets `sound: "thwip"` when not quick), `core/SpriteLayer.qml` (word item: on `visible` turning true with `word.sound`, `Sounds.play(word.sound)`), `docs/modes/spiderman.md` (the swing section mentions the sound)
- Test: `tests/tst_sprites.qml`

**Interfaces:**
- Consumes: `Sounds.play` (Task 1; stub records into `Sounds.played`).
- Produces: pose word field `sound: string` (optional) — any move can request a sound with its word.

- [ ] **Step 1: Write the failing tests** in `tests/tst_sprites.qml`: create `WebShot` (`quick: false`), call `pose(c, c.t0 + 10)` with a minimal context like the file's existing WebShot/WebSwing tests → `word.sound === "thwip"`; with `quick: true` → `word === null`. Create a `SpriteLayer`, clear `Sounds.played`, set `pose` to one with `word: { text: "THWIP!", t: 0.1, sound: "thwip" }` → `Sounds.played` equals `["thwip"]`; set another pose with the same visible word (t 0.2) → still one entry; a word without `sound` → no entry.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement** both edits (only the rising edge of the word's visibility plays).
- [ ] **Step 4: Run** `scripts/test.sh 2>&1 | grep -E "Totals|FAIL"` → no FAIL.
- [ ] **Step 5: Commit** `feat(spiderman): the swing's web shot thwips`.

### Task 4: Reasons for swap, dock and shot

**Files:**
- Modify: `services/LauncherPanel.qml` (+ its lib in `services/lib/` — find the one `L` refers to), `components/launcher/AppGrid.qml` (ModeSurface `reason`), `services/PhonePanel.qml`, `services/lib/` phone lib (`P`), `components/phone/PhoneCentre.qml` (ModeSurface `reason`), `core/Choreography.qml` (doc comment: `reason` also set before `shown` turns true: "swap", "dock"; leaving: also "shot", "swap", "dock")
- Test: `tests/tst_launcher.qml`, `tests/tst_phone.qml`

**Interfaces:**
- Produces: `L.formReason(from: string, to: string) → "swap" | ""` ("swap" when both non-empty and different); `LauncherPanel.formReason: string`, set before `view` changes in every path that assigns `view`. `P.centreReason(action: string) → "dock" | "shot" | ""` ("pin", "unpin", "pinKey" → "dock"; "shot" → "shot"); `PhonePanel.centreReason: string`, set in `apply()` before `centre` changes. `outOfWay` closes with action `"shot"` instead of calling `close()`.
- AppGrid's surface: `reason: LauncherPanel.formReason`; PhoneCentre's: `reason: PhonePanel.centreReason`.

- [ ] **Step 1: Write the failing tests:** `L.formReason("spotlight","grid") === "swap"`, `("grid","spotlight") === "swap"`, `("","grid") === ""`, `("grid","") === ""`; `P.centreReason("pin") === "dock"`, `("unpin")`, `("pinKey")` → "dock", `("shot") === "shot"`, `("close") === ""`, `("esc") === ""`.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement** the two lib functions and the service/component wiring. Check `P.handsBack("shot")` behaves like `"close"` for the hand-back (adjust `handsBack` if it lists actions).
- [ ] **Step 4: Run** `scripts/test.sh 2>&1 | grep -E "Totals|FAIL"` → no FAIL.
- [ ] **Step 5: Commit** `feat(launcher,phone): tell choreographies about swaps, docking and shots`.

### Task 5: Entrance base and the app grid splash

**Files:**
- Create: `modes/spiderman/entrance/WebEntrance.qml`, `modes/spiderman/entrance/Splash.qml`, `modes/spiderman/entrance/qmldir`, `tests/tst_entrances.qml`
- Modify: `modes/spiderman/ModePack.qml` (`appgrid: splash`), `tests/qmldir_test.sh` if it lists module dirs

**Interfaces:**
- Consumes: `Choreography` (`target`, `body`, `shown`, `reason`, `speed`), `Sounds.play`.
- Produces: `WebEntrance` (extends `Choreography`): `property var plainReasons: ["swap","dock"]`; `readonly property Item moved: body ?? target`; `function playIn()` / `function playOut()` (overridden); plain path = 160 ms in / 120 ms out fade + 8 px slide like Normal's FadeSlide; reason `"shot"` = hide at once; full entrance calls `Sounds.play("thwip")` at its web/burst moment; `onTargetChanged` and `Component.onDestruction` reset `moved.scale = 1`, `moved.rotation = 0`, clear any transforms it added, and snap `target.visible/opacity` to `shown`.
- `Splash`: target opacity fades (the dim); `moved` (body) slams: scale 1.35→0.96→1, rotation −6°→1°→0, ~500 ms in (`Easing.OutBack`-like); behind it a halftone burst (radial red/yellow dots, drawn by the choreography as a child placed under `moved`) grows from centre then fades by ~300 ms, plus a big THWIP! word (Theme.titleFont, ink outline, as in `SpriteLayer`) popping ~280 ms. Out (~380 ms): reverse — body shrinks to 0.85 and tilts −6° while fading; no burst, no sound.
- AppGrid's body: wrap the search field and grid in one `Item { id: content }` filling the scrim (no visible change), `body: content` on the surface.

- [ ] **Step 1: Write the failing tests** (`tests/tst_entrances.qml`, `import "../modes/spiderman/entrance"`): with a 400×300 `target` and child `body`:
  - `test_entranceEnds`: `shown = true` → `tryCompare(target, "opacity", 1)`, body `scale` 1, `rotation` 0, `target.visible`; `Sounds.played` contains "thwip" once.
  - `test_exitEnds`: then `shown = false` → `tryCompare(target, "visible", false)`; no new sound.
  - `test_reverseMidway`: `shown = true`, wait 100 ms, `shown = false` → ends invisible; and the reverse (false mid-exit → true) ends visible, opacity 1, scale 1.
  - `test_swapPlain`: `reason = "swap"` then `shown = true` → body `scale` never ≠ 1 (sample with a `Connections` on `scaleChanged`), no sound.
  - `test_shotInstant`: shown, then `reason = "shot"; shown = false` → `target.visible === false` immediately.
  - `test_swapMidEntrance`: `shown = true`, wait 100 ms, `reason = "swap"; shown = false; shown = true` → ends scale 1, rotation 0, opacity 1.
  - `test_destroyMidEntranceResets`: `shown = true`, wait 100 ms, destroy the Splash → body `scale` 1, `rotation` 0.
  - Write these as a shared function `checkEntrance(component)` so Tasks 6–7 call it with their components.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement** `WebEntrance`, `Splash`, the qmldir, AppGrid's `content` wrapper and the pack entry.
- [ ] **Step 4: Run** `scripts/test.sh 2>&1 | grep -E "Totals|FAIL"` → no FAIL.
- [ ] **Step 5: Live check** in Spider-Man: SUPER+Enter plays the splash; Tab to spotlight and back is a plain swap; Esc plays the reverse; Normal mode unchanged.
- [ ] **Step 6: Commit** `feat(spiderman): the app grid opens as a splash page`.

### Task 6: Wallpaper picker net

**Files:**
- Create: `modes/spiderman/entrance/NetIn.qml`
- Modify: `modes/spiderman/entrance/qmldir`, `modes/spiderman/ModePack.qml` (`picker: netIn`), `components/wallpaper/PickerWindow.qml` (`body: stage` on the surface), `tests/tst_entrances.qml`

**Interfaces:**
- Consumes: `WebEntrance` (Task 5).
- Produces: `NetIn`. In: target fades in (~200 ms); a web net (inked radial + spoke lines, a `Canvas` or `Shape` child of the choreography over the full target) is shot from the centre (scale 0.1→1.05→1, ~300 ms) with thwip; `moved` (the stage) springs scale 0.1→1.05→1 with it; the net then fades out over ~200 ms starting ~300 ms after the stage lands. Out (~350 ms): stage shrinks toward 0.3 and fades, target fades; no net, no sound.

- [ ] **Step 1: Write the failing test:** `test_netIn` calls `checkEntrance(netInComponent)`; plus `test_netGone`: after the entrance, the net item's `opacity` reaches 0 within 1000 ms.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `scripts/test.sh 2>&1 | grep -E "Totals|FAIL"` → no FAIL.
- [ ] **Step 5: Live check:** SUPER+W in Spider-Man, both picker styles (Settings → wallpaper style slices and cards).
- [ ] **Step 6: Commit** `feat(spiderman): the wallpaper picker is caught in a web`.

### Task 7: Phone yank

**Files:**
- Create: `modes/spiderman/entrance/PhoneYank.qml`
- Modify: `modes/spiderman/entrance/qmldir`, `modes/spiderman/ModePack.qml` (`phone: phoneYank`), `components/phone/PhoneCentre.qml` (`body: body` on the surface), `tests/tst_entrances.qml`, `docs/modes/spiderman.md` (describe all three entrances and the sound; delete "Not yet"; the sounds folder, the file name `thwip.ogg`, the Settings row), `docs/components/phone.md` if it describes the motion

**Interfaces:**
- Consumes: `WebEntrance` (Task 5), reasons "dock"/"shot" (Task 4).
- Produces: `PhoneYank`. In (~550 ms): `moved` starts at scale 0.08 with `Rotation` transforms (axis y −70°, z −30°), pulled to scale 1.05 with y +12°, z +5°, then settles at 1 / 0° (overshoot), with perspective from the y-axis `Rotation`; one inked web from the bottom-centre edge of the target to the body's centre, visible while pulling and dropping away (fade ~150 ms) once it lands; thwip and THWIP! word as the web fires. Out (~400 ms): the same backwards (shrinks to 0.08 tumbling) with the target fading; no web, no sound. Reason "dock": plain path (as Normal's phone today). Reason "shot": hide at once.

- [ ] **Step 1: Write the failing test:** `test_phoneYank` calls `checkEntrance(phoneYankComponent)`; `test_dockPlain` (reason "dock" → no scale change, no sound).
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement**, and the docs.
- [ ] **Step 4: Run** `scripts/test.sh 2>&1 | grep -E "Totals|FAIL"` → no FAIL.
- [ ] **Step 5: Live check:** SUPER+A (tumble in), Esc (tumble out), SUPER+SHIFT+A pin/unpin (no tumble), a screenshot with the centre phone open (phone gone at once).
- [ ] **Step 6: Commit** `feat(spiderman): the phone is yanked out from behind the screen`.

### Task 8: The clip (checkpoint with the user)

**Files:** none in git (the clip lives in `~/.local/share/vesta/sounds/spiderman/thwip.ogg`).

- [ ] **Step 1:** Search freesound.org (licence filter CC0, else CC-BY) for short web-shot / "thwip" / whoosh-snap clips; download 2–3 candidates into their own empty folder in the scratchpad; trim each to ≤ 300 ms with `ffmpeg` and convert to Ogg Vorbis.
- [ ] **Step 2:** Play each to the user (`pw-play --volume=0.5 <file>`), with name, author, licence and link. **Wait for the user to choose.**
- [ ] **Step 3:** Copy the chosen one to `~/.local/share/vesta/sounds/spiderman/thwip.ogg`; note author/licence in `~/.local/share/vesta/sounds/spiderman/CREDITS.txt`.
- [ ] **Step 4: Live check with the user:** keyboard swing thwips; grid/picker/phone entrances thwip; quick re-presses within 1.5 s are silent; Mode sounds off → silent; system mute → silent; volume slider changes loudness.

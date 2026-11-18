# Spider-Man Window Frames Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In Spider-Man mode, application windows get a chosen comic frame (Ink panel / Brush / None) drawn by the imgborders Hyprland plugin, applied live and gone after leaving the mode.

**Architecture:** A mode lists its frames (`ModeDef.windowFrames`); the user's pick per mode is `Settings.modeFrames`. A pure helper (`core/lib/windowframe.js`) turns the pick into plugin-guarded Lua that `Hypr.luaOf` appends to the mode's Lua, so it rides the existing eval-on-enter / reload-on-leave path. Frame PNGs are original art drawn by a committed script.

**Tech Stack:** Quickshell QML + JS, Hyprland 0.57 Lua (`hyprctl eval`), imgborders (locally patched, see spec), Python + Pillow via `uv run` for the art, qmltestrunner + bash tests (`scripts/test.sh`).

**Spec:** `docs/superpowers/specs/2026-11-18-spiderman-frames-design.md`

## Global Constraints

- Never edit `~/.config/hypr`; all Hyprland changes go through the mode's Lua (`Hypr.luaOf`).
- The frame Lua runs only when imgborders is loaded (`hl.get_loaded_plugins()`); without it the mode keeps `border_size = 3`, red active / black inactive.
- Choices: `ink` ("Ink panel", default, first), `brush` ("Brush"), and `"none"` ("None").
- `Settings.modeFrames` is `{ mode: id }`; missing / `""` / unknown id = the mode's first frame; `"none"` = off.
- Frame images sized to the drawing: ink slice 16 px, brush slice 14 px (no 48 px slices). `insets = 0`, `scale` left at the plugin default.
- Brush has a thin white outer edge (reads on dark wallpapers).
- Python runs through `uv run` (script header `# /// script` / `dependencies = ["pillow"]`).
- Merges: `git merge --no-ff` only. Review the staged diff before every commit.

## Review Focus

- Install path with a space or quote in it → the image path in the Lua must stay a valid Lua string (Task 2 test `test_luaEscapesPath`).
- A saved frame id that the mode no longer has → falls back to the first frame, not off or broken (Task 2 test `test_unknownIdFallsBack`).
- Changing the Spider-Man frame while in Normal → no Hyprland reload in Normal (Task 2 step: re-apply only when the current mode has frames).
- imgborders not loaded → the Lua must not error, borders stay plain (Task 2 test `test_luaGuardedByPlugin`; live check in Task 3).
- Leaving the mode → frames gone on already-open windows (Task 3 live check; relies on the reload path and the plugin patch).

---

### Task 1: Frame art

**Files:**
- Create: `modes/spiderman/art/frames/frames.py`
- Create: `modes/spiderman/art/frames/ink.png`, `modes/spiderman/art/frames/brush.png` (generated, committed)
- Test: `tests/windowframes_test.sh`

**Interfaces:**
- Produces: `ink.png` 48×48 (slice 16), `brush.png` 42×42 (slice 14), centre slice fully transparent. `uv run modes/spiderman/art/frames/frames.py <outdir>` writes both.

- [ ] **Step 1: Write the failing test** `tests/windowframes_test.sh` (same `fail()` style as `tests/sprites_build_test.sh`): regenerate into a `mktemp -d`; with `uv run -q --with pillow python -I -c ...` assert for each of `ink.png:16`, `brush.png:14`: committed file exists, size is `3S × 3S`, every pixel in the centre `S..2S` square has alpha 0, the outer slices are not all transparent, and the regenerated image's `tobytes()` equals the committed one's (pixel compare, not file bytes).

- [ ] **Step 2: Run it, expect FAIL** — `bash tests/windowframes_test.sh` → fails, "frames.py" / PNGs missing.

- [ ] **Step 3: Implement `frames.py`**. Draw each frame by a per-pixel function of the square distance `d` outside the window rect (the centre slice), supersampled ×4 then `LANCZOS` down. Edge patterns must repeat with the slice size `S` (edges tile).
  - ink (S=16): ink `#0b0b0f` for `0 ≤ d < 5`, white `#f2f2f2` gutter `5 ≤ d < 9`, shadow `rgba(0,0,0,140)` where the gutter shape shifted by (6,6) covers and `d ≥ 9`.
  - brush (S=14): with `t = x + y`, ink width `w = 4 + 1.1·sin(2πt/(S/2)) + 0.5·sin(2πt/(S/3))`; ink `0 ≤ d < w`; blue `#1c3f94` `w ≤ d < w+1.5`; broken outer ink line `8 ≤ d < 10` where `t mod (S/2) < 0.7·S/2`; white outer edge `10 ≤ d < 11.5` on the same dashes.
  - Default output dir = the script's own folder.

- [ ] **Step 4: Generate the PNGs and run the test** — `uv run modes/spiderman/art/frames/frames.py` then `bash tests/windowframes_test.sh` → no output, exit 0. Look at both PNGs (scaled up) and check they match the mockups.

- [ ] **Step 5: Commit** — `git add modes/spiderman/art/frames tests/windowframes_test.sh && git commit -m "feat(spiderman): comic window frame art"`

### Task 2: Frame choice applied through the mode's Lua

**Files:**
- Create: `core/lib/windowframe.js`
- Test: `tests/tst_windowframe.qml`
- Modify: `core/ModeDef.qml` (new property next to `hyprLua`), `core/Settings.qml` (alias next to `modeCursors` + adapter `property var modeFrames: ({})`), `core/Hypr.qml` (`luaOf`, re-apply on change), `modes/spiderman/ModePack.qml` (`windowFrames`)

**Interfaces:**
- Consumes: Task 1 PNG paths and slice sizes.
- Produces:
  - `ModeDef.windowFrames: var` — `[{ id: string, name: string, image: string /* absolute path */, sizes: int }]`, default `[]`.
  - `Settings.modeFrames: var` — `{ mode: id }`.
  - `WF.chosen(frames: Array, id: string|undefined) -> object|null` — `null` for `"none"` or empty `frames`; first frame for missing / `""` / unknown id.
  - `WF.lua(frame: object|null) -> string` — `""` for null.
  - `WF.choiceId(frames, id) -> string` — the id `chosen` resolved to, or `"none"` (used by the Settings row in Task 3).

- [ ] **Step 1: Write the failing tests** in `tests/tst_windowframe.qml` (import `"../core/lib/windowframe.js" as WF`), with `F = [{ id: "ink", name: "Ink panel", image: "/a/ink.png", sizes: 16 }, { id: "brush", name: "Brush", image: "/a/brush.png", sizes: 14 }]`:
  - `test_defaultIsFirst`: `WF.chosen(F, undefined).id === "ink"`, same for `""`.
  - `test_pickedFrame`: `WF.chosen(F, "brush").id === "brush"`.
  - `test_noneIsOff`: `WF.chosen(F, "none") === null`; `WF.lua(null) === ""`.
  - `test_noFrames`: `WF.chosen([], "ink") === null`.
  - `test_unknownIdFallsBack`: `WF.chosen(F, "gone").id === "ink"`.
  - `test_luaSetsPlugin`: `WF.lua(F[1])` contains `image = "/a/brush.png"`, `sizes = 14`, `insets = 0`.
  - `test_luaGuardedByPlugin`: it contains `hl.get_loaded_plugins()` and `"imgborders"`, and the `hl.config` sits inside that check.
  - `test_luaEscapesPath`: for image `/x/it's "a" dir/ink.png` the Lua contains `"/x/it's \"a\" dir/ink.png"`.
  - `test_choiceId`: `choiceId(F, undefined) === "ink"`, `choiceId(F, "none") === "none"`, `choiceId(F, "gone") === "ink"`.

- [ ] **Step 2: Run, expect FAIL** — `scripts/test.sh 2>&1 | grep -A3 WindowFrame` → fails, file not found.

- [ ] **Step 3: Implement `core/lib/windowframe.js`** (`.pragma library`). Lua shape (one line is fine):
  `for _, p in ipairs(hl.get_loaded_plugins()) do if p.name == "imgborders" then hl.config({ plugin = { imgborders = { image = <JSON.stringify(path)>, sizes = N, insets = 0 } } }) end end`

- [ ] **Step 4: Run, expect PASS** — `scripts/test.sh` → all green (count = previous + 9).

- [ ] **Step 5: Wire it in.**
  - `ModeDef.windowFrames` with a comment: application-window frames drawn by the imgborders plugin; the first is the default.
  - `Settings.modeFrames` alias + comment like `modeCursors` ("none" = off).
  - `Hypr.luaOf(mode)`: after the mode's `hyprLua`, push `WF.lua(WF.chosen(def?.windowFrames ?? [], Settings.modeFrames?.[mode]))` when non-empty.
  - `Hypr`: `Connections { target: Settings; function onModeFramesChanged() }` → when `Mode.ready` and `(Mode.def?.windowFrames ?? []).length > 0`, `root.apply(M.hyprActions(lastApplied.text(), root.luaOf(Mode.current), "switch"))` (same call `speedSettle` makes; no settle timer needed).
  - Spider-Man `ModePack.windowFrames`: `ink` "Ink panel" sizes 16, `brush` "Brush" sizes 14, images resolved like `matugen` (`decodeURIComponent(Qt.resolvedUrl("art/frames/ink.png")...)`). Update the round comment (Round 6: window frames).

- [ ] **Step 6: Verify** — `scripts/test.sh` green (incl. `qmldir_test`, `frames_test`). `./install.sh --no-deps`, restart qs cleanly (check `pgrep -af 'quickshell|^qs '` shows one instance), switch to Spider-Man: already-open tiled windows show the ink frame; `hyprctl getoption plugin:imgborders:image` is the installed `ink.png`.

- [ ] **Step 7: Commit** — `git add core/lib/windowframe.js tests/tst_windowframe.qml core/ModeDef.qml core/Settings.qml core/Hypr.qml modes/spiderman/ModePack.qml && git commit -m "feat(spiderman): window frames through the mode's Lua"`

### Task 3: Settings row, docs, live check

**Files:**
- Modify: `components/settings/LookPage.qml` (after the "Cursor size" row)
- Modify: `docs/modes/spiderman.md` (new "Window frames" section; drop "image borders" from "Not yet"), `docs/components/settings.md` if it lists Look rows

**Interfaces:**
- Consumes: `ModeDef.windowFrames`, `Settings.modeFrames`, `WF.choiceId` (Task 2).

- [ ] **Step 1: Add the row.** `ChoiceRow { label: "Window frame" }`, visible when `(Mode.def?.windowFrames ?? []).length > 0`; model = the frames' `{ id, name }` + `{ id: "none", name: "None" }`; `current: WF.choiceId(frames, Settings.modeFrames?.[Mode.current])`; `onPicked` writes a copy of `Settings.modeFrames` with `[Mode.current] = id` (assign a new object so the change signal fires).

- [ ] **Step 2: Docs.** Spider-Man guide section: what the two frames are, the Settings row, that it needs the imgborders plugin (optional; without it plain red/black borders), the local patch (`~/Scripts/Others/imgborders`, branch `vesta-live-config`) and why (live changes, freeing space), how to redraw the art (`uv run modes/spiderman/art/frames/frames.py`), fullscreen windows have none.

- [ ] **Step 3: Run tests** — `scripts/test.sh` green.

- [ ] **Step 4: Live check** (install, clean qs restart). With windows already open in Spider-Man: Settings → Look → Window frame: Ink panel → Brush → None → Ink panel, each lands on every open window; switch to Normal → frames and their space gone; back to Spider-Man → ink frame back. Unload test not needed (plugin-guard covered by unit test). Screenshot each step with `grim` to check.

- [ ] **Step 5: Commit** — `git add components/settings/LookPage.qml docs && git commit -m "feat(settings): window frame choice; docs"`

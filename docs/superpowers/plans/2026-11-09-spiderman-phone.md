# Spider-Man phone Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In Spider-Man mode the phone looks like a comic page (mockup A) over the user's wallpaper; Normal's phone is unchanged.

**Architecture:** Extend the frames seam (round 2) with six phone roles and two
frame channels (`index` in, `tilt` out). Normal maps the roles to `Plain` or
`null` so it draws exactly today's look; Spider-Man gets one small frame per
new role. The phone's components swap their own `Rectangle` backgrounds for
`ModeFrame`s and read text colours from them.

**Tech Stack:** QML (Qt 6, Quickshell), QtQuick.Shapes, qmltestrunner, bash guards.

**Spec:** `docs/superpowers/specs/2026-11-09-spiderman-phone-design.md` (parent: `docs/superpowers/specs/2026-11-09-spider-man-mode-design.md`)

## Global Constraints

- The look comes from the mode through `ModeFrame` roles; no `if (mode === …)` in components.
- New roles go in `FRAME_ROLES` (`core/lib/modes.js`); Normal's pack defines every role (`Plain` or `null`).
- Normal's phone must look exactly as today: every hint passed to a `ModeFrame` is the value the old `Rectangle` had.
- The wallpaper stays behind the home screen.
- Test command: `QML_XHR_ALLOW_FILE_READ=1 /usr/lib/qt6/bin/qmltestrunner -import tests/stubs -input tests` plus `tests/*.sh`.
- Install with `./install.sh --no-deps`; one `qs -c vesta` (kill the older PID); never write `~/.config/hypr`.

## Review Focus

1. A tall or long app name / song title on a tag or bubble: elides inside the box, never spills out.
2. Normal mode: a pixel-for-pixel same home screen (no new padding from `null` frames, untilted time, same badge font).
3. A dark, busy wallpaper: every home-screen text sits on a box in Spider-Man.
4. Pinned (docked) phone: the strips and keys draw the same as centred; the put-away key shows.
5. Switching mode while the phone is open swaps the frames without losing the open app.

---

### Task 1: Core seam for the phone

**Files:**
- Modify: `core/lib/modes.js` (FRAME_ROLES), `core/Frame.qml`, `core/ModeFrame.qml`, `core/Theme.qml`, `tests/stubs/qs/core/Theme.qml`, `modes/normal/ModePack.qml`
- Test: `tests/tst_frames.qml`

**Interfaces:**
- Produces:
  - roles `caption`, `tile`, `badge`, `tag`, `strip`, `key` appended to `FRAME_ROLES` in that order.
  - `Frame.index: int` (in, default 0) and `ModeFrame.index: int` forwarded by binding like `active`.
  - `Frame.tilt: real` (out, default 0, degrees) and `ModeFrame.tilt` read like `inset` (0 with no frame).
  - `Frame.padding: int` (out, default 0): room the frame wants around its content; `ModeFrame.padding` 0 with no frame.
  - `Theme.title(px: real): int` = `Math.round(px * titleScale)` (stub: same).
  - Normal: `caption: null, tag: null, strip: null, tile: plain, badge: plain, key: plain`; style gains `homeGlyph: 0xF0766`.

- [ ] **Step 1: Write the failing tests** in `tests/tst_frames.qml`:
  - `test_rolesListed`: list ends `…, "knob", "caption", "tile", "badge", "tag", "strip", "key"`.
  - `test_normalDefinesEveryRole`: also `compare(f.caption, null); compare(f.tag, null); compare(f.strip, null)`.
  - `test_normalStyle`: `compare(s.homeGlyph, 0xF0766)`.
  - `test_indexAndTiltPass`: a ModeFrame with `frame:` an inline Component of `Frame { tilt: -2; padding: 5 }` and `index: 4` → `mf.tilt === -2`, `mf.padding === 5`, the loaded item's `index === 4`; with `frame: null` → `tilt 0`, `padding 0`.
- [ ] **Step 2: Run** the test command. Expected: those four FAIL (list mismatch, undefined).
- [ ] **Step 3: Implement** the Interfaces above.
- [ ] **Step 4: Run** the test command. Expected: all pass, plus `tests/frames_test.sh` ok.
- [ ] **Step 5: Commit** `feat(frames): phone roles, index/tilt/padding channels, Theme.title`.

### Task 2: Spider-Man's phone frames

**Files:**
- Create in `modes/spiderman/`: `Caption.qml`, `ComicTile.qml`, `Starburst.qml`, `Tag.qml`, `InkStrip.qml`, `ComicKey.qml`
- Modify: `modes/spiderman/ModePack.qml` (frames + `homeGlyph: 0xF11EA`), `modes/spiderman/qmldir` if it lists files
- Test: `tests/tst_spiderman.qml`

**Interfaces:**
- Consumes: Task 1 roles and channels; `InkBox` (objectName `inkBody`).
- Produces (Theme values: accent `#c8102e`, surface `#1c3f94`, highlight `#ffd23f`, ink `#0b0b0f`, text `#f2f2f2`):
  - `Caption` (role caption): InkBox fill highlight, stroke 3, shadow 4 (`inset: 4`); `foreground` accent, `letterShadow` ink, `tilt: -2`, `padding: 8`.
  - `ComicTile` (role tile): InkBox fill `[accent, surface, highlight][index % 3]`, stroke 3, shadow 3 (`inset: 3`); `foreground` ink on yellow, else `#ffffff`.
  - `Starburst` (role badge): a 12-point star `Shape` (objectName `star`, property `fillColor` = highlight), ink stroke 1.5; `foreground` ink.
  - `Tag` (role tag): InkBox fill text, stroke 2, shadow 0; `foreground` ink, `muted` ink at 0.7, `capitalization` AllUppercase, `strong` true, `padding: 4`.
  - `InkStrip` (role strip): a Rectangle objectName `strip`, colour ink; `foreground` `#ffffff`, `strong` true.
  - `ComicKey` (role key): InkBox fill text, stroke highlight width 2, shadow 0, square; `foreground` ink.

- [ ] **Step 1: Write the failing tests**: `test_everyFrameBuilds` gains the six names; `test_phoneLikeMockup` asserts each Produces line above (tile at index 0,1,2,3 → accent, surface, highlight, accent; tile 2 foreground ink, tile 0 `#ffffff`); `test_style` asserts `homeGlyph === 0xF11EA`. `test_everyRoleIsComic` already covers the pack mapping.
- [ ] **Step 2: Run.** Expected: FAIL (files missing, roles unmapped).
- [ ] **Step 3: Implement** the six frames and map them in `frames:`.
- [ ] **Step 4: Run.** Expected: all pass.
- [ ] **Step 5: Commit** `feat(spiderman): comic frames for the phone`.

### Task 3: The phone's home, bars and keys use the frames

**Files:**
- Modify: `components/phone/HomeScreen.qml`, `AppIcon.qml`, `NowPlayingStrip.qml`, `StatusBar.qml`, `NavBar.qml`, `NavButton.qml`, `TopButton.qml`, `PhoneBody.qml` (hint line)
- Create: `tests/phone_frames_test.sh`

**Interfaces:**
- Consumes: Tasks 1–2.
- Produces: `tests/phone_frames_test.sh` — a table `file:role` that fails naming any file lacking `role: "<role>"`; covers `HomeScreen:caption`, `HomeScreen:tag`, `AppIcon:tile`, `AppIcon:badge`, `AppIcon:tag`, `NowPlayingStrip:bubble`, `StatusBar:strip`, `NavBar:strip`, `NavButton:key`, `TopButton:control`, `PhoneBody:tag`.

Rules for each conversion (Normal stays exact):
- Time: a `ModeFrame { role: "caption" }` sized to the text plus `2 * padding`, `rotation: tilt`, centred; text `Theme.titleFont`, `Theme.titleWeight`, `Theme.title(72)`, colour `foreground` (hint `textColor: "white"`), ink drop when `letterShadow.a > 0` (as ModeTitle does).
- Date + weather: one `ModeFrame { role: "tag" }` around both, padding from the frame; text colours `foreground`/`muted` (hints white / white 0.8); capitalization from the frame.
- AppIcon: tile = `role: "tile"` with hints `radius 18, color tint, borderWidth 0, textColor "white"`, `index` from HomeScreen's repeater; badge = `role: "badge"` with hints `radius 10, color rgba(0,0,0,0.7), borderWidth 0`; number in `Theme.titleFont`/`Theme.titleWeight`/`Theme.title(11)`, colour badge `foreground`; name = `role: "tag"` sized to the text, elided at 76 px.
- NowPlayingStrip: `role: "bubble"`, hints `radius 16, color rgba(0,0,0,0.35), borderWidth 0, textColor white, mutedColor white 0.7`; height `64 + extraHeight`, content in the top 64; TopButtons' glyph colour from the strip's `foreground`.
- StatusBar / NavBar: a `role: "strip"` ModeFrame filling the bar behind the row; text/glyph colours its `foreground`.
- NavButton: `role: "key"`, hints = today's round hover fill (`radius 20`, `borderWidth 0`); glyph colour `foreground`. Home's glyph is `Mode.style("homeGlyph") ?? 0xF0766`.
- TopButton: `role: "control"` with today's hints; glyph colour `foreground`.
- Hint line: `role: "tag"` around the text, centred, sized to it; colour `muted` (hint white 0.5).

- [ ] **Step 1: Write `tests/phone_frames_test.sh`** with the table above.
- [ ] **Step 2: Run it.** Expected: FAIL listing all eleven pairs.
- [ ] **Step 3: Convert** the files by the rules.
- [ ] **Step 4: Run** it and the full test command. Expected: `phone frames: ok`, suite green.
- [ ] **Step 5: Live check**: install, one instance, mode spiderman, `qs -c vesta ipc call phone open home`, `grim` the focused monitor, crop, look: caption tilted, tiles red/blue/yellow, starbursts, tags, bubble, black strips, spider home key. Then `mode set normal`, same shot: matches the round-2 screenshot. Close the phone.
- [ ] **Step 6: Commit** `feat(phone): home screen, bars and keys drawn by the mode`.

### Task 4: Apps inside the phone

**Files:**
- Modify: `components/phone/common/PillButton.qml`, `Tabs.qml`, `Chips.qml`, `Switch.qml`, `Field.qml`, `Stepper.qml`; `RingPopup.qml`; `music/ControlButton.qml`, `music/Progress.qml`, `music/PlayerSwitch.qml`; `calculator/CalculatorApp.qml` (Key); `kdeconnect/PhoneAction.qml`; display numerals / headings at `Theme.body(18+)` in the apps (list from `grep -rnE "pixelSize: Theme.body\((1[8-9]|[2-9][0-9])" components/phone`)
- Modify: `tests/phone_frames_test.sh`

**Interfaces:**
- Consumes: round 2's `control` (active / filled → yellow), `track` (active → red), `knob`, `caption`.
- Produces: guard rows `common/PillButton:control`, `common/Tabs:control`, `common/Chips:control`, `common/Switch:track`, `common/Switch:knob`, `common/Field:control`, `common/Stepper:control`, `RingPopup:caption`, `music/ControlButton:control`, `music/Progress:track`, `music/PlayerSwitch:control`, `calculator/CalculatorApp:control`, `kdeconnect/PhoneAction:control`.

Rules:
- Buttons: `primary` → `filled: true`; `danger` → `urgent: true`; on tab/chip → `active: true`; text/glyph colour `foreground`, capitalization and `strong` (ExtraBold) from the frame, as round 2's settings rows.
- RingPopup: `role: "caption"`, `urgent: true`, today's hints; no rotation (buttons stay level); text colour `foreground`.
- Numerals and headings ≥ 18 px: family `Theme.titleFont`, size `Theme.title(px)`; weight `Theme.titleWeight` only where it is DemiBold today, else unchanged.

- [ ] **Step 1: Add the rows** to the guard.
- [ ] **Step 2: Run.** Expected: FAIL listing the thirteen new pairs.
- [ ] **Step 3: Convert.**
- [ ] **Step 4: Run** guard + full suite. Expected: ok, green.
- [ ] **Step 5: Live check**: open music, clock (timer page), calendar, calculator, notes in Spider-Man and once in Normal via `phone open <app>`; shoot each; text readable, nothing clipped.
- [ ] **Step 6: Commit** `feat(phone): apps' controls and headings drawn by the mode`.

### Task 5: Docs

**Files:** `docs/core.md` (new roles and channels in "Frames: how things are drawn"), `docs/modes/spiderman.md` (the phone), `docs/components/phone.md` (one line: modes dress the home screen).

- [ ] **Step 1: Write** the three updates.
- [ ] **Step 2: Run** full suite + `tests/*.sh`. Expected: green.
- [ ] **Step 3: Commit** `docs: the Spider-Man phone`.

# Spider-Man mode, round 2: the comic look on every part Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** With Spider-Man mode on, every Vesta part is drawn in the comic
look: ink outlines, hard shadows, halftone fills, square corners, comic
lettering for titles, skewed workspace blocks, speech-bubble notifications.
Normal looks exactly as it does today.

**Architecture:**
- **A drawing seam, next to the motion seam.** `ModeDef` gains `frames`
  (role → Component) and `style` (a few shape tokens). Components stop drawing
  their own backgrounds. They place a `ModeFrame { role: "panel" }` that loads
  the active mode's frame for that role, which falls back to Normal's like
  everything else.
- **Normal's look moves into the frames as *hints*.** The component tells the
  frame what Normal would draw (`radius`, `color`, `borderColor`, ...).
  Normal's single `Plain` frame draws exactly those hints, so Normal stays
  pixel-identical. Other modes read the role and the state (`active`,
  `urgent`, `filled`) and draw their own look, ignoring the hints they don't
  want.
- **Titles and small shapes.** `ModeTitle` is the one heading type, drawn on
  the mode's `title` frame in `Theme.titleFont`. `Theme.radius` comes from the
  mode's `style`, so every inner row, tile and button goes square in
  Spider-Man without touching it.
- **Not in this round** (spec order): web entrances and the swing (round 3),
  tethers, cobwebs, yanks, THWIP and sound (rounds 3–4), the skyline focus view
  and the "a mode replaces a whole view" seam (round 5), imgborders (round 6).
  Spider-Man keeps Normal's choreographies until then.

**Tech Stack:** Quickshell/QML (QtQuick, QtQuick.Shapes), `qmltestrunner`,
bash, `rsvg-convert` (halftone tile), the Bangers font (SIL OFL).

**Spec:** `docs/superpowers/specs/2026-11-09-spider-man-mode-design.md` (and
the main spec `docs/superpowers/specs/2026-10-23-multimode-shell-design.md`).
Round 1: `docs/superpowers/plans/2026-11-09-spiderman-round1.md` (merged).

## Global Constraints

- "Everything should fit in. Not a single piece should feel out of place." A
  surface still drawn in Normal's look while the mode is on is a failure.
- Components grow no `if (mode === "spiderman")` branches. The look comes from
  the mode. The seam must also suit Sekiro (shoji), Iron Man (HUD brackets) and
  Percy Jackson (water).
- Content stays easy to read. The comic style lives in frames, titles and
  motion. Body text keeps `Theme.fontFamily` (Inter); only titles and the bar
  clock use comic lettering.
- Look values from the approved mockup (`look.html` option B), to tune: ink
  outline 3 px (2 px on small pieces), hard shadow 6 px right and down in ink,
  halftone white dots on a 7 px grid (mockup alpha .18), skew −12°, red
  `#c8102e`, blue `#1c3f94`, ink `#0b0b0f`, yellow `#ffd23f`, white `#f2f2f2`.
  Use `Theme` roles (`accent`, `surface`, `ink`, `highlight`, `text`), never
  literals in frames.
- Copyrighted art stays out of the repo. Bangers is SIL OFL and goes in with
  its licence. Raster art is pre-rendered with `rsvg-convert` from a committed
  SVG.
- Input never waits on drawing. Frames are pure backgrounds: no MouseArea, no
  focus, no `enabled`.
- Small files with one job each, and comments that explain *why*.
- Tests: `QML_XHR_ALLOW_FILE_READ=1 /usr/lib/qt6/bin/qmltestrunner -input tests`,
  `bash tests/qmldir_test.sh`, `bash tests/install_test.sh`, and (new)
  `bash tests/frames_test.sh`. In qmltestrunner, `qs.core` doesn't resolve:
  build packs and core types from source with the import rewritten to
  `../core` (see `tst_spiderman.qml` `pack()`).
- Live-test safety: install with `./install.sh --no-deps`. Never leave two
  `qs -c vesta` instances (check `pgrep -af "qs -c vesta"` after a restart and
  kill the older one). Never inject keys; the user does the hands-on checks.
- Review the staged diff before every commit.

## Review Focus

1. **Normal must stay identical.** Each conversion copies the old Rectangle's
   exact radius, colour, border width and colour into the hints, including
   state-dependent ones (urgent border, selected card, hovered row).
   `tst_frames` pins that `Plain` draws its hints. The reviewer diffs every
   converted Rectangle against its hints.
2. **Switching mode with a panel open.** The frame swaps live under content
   that keeps its focus, `Keys` and scroll. `ModeFrame` is the focused item and
   the Loader is only its background. `tst_frames` pins that the children
   survive a frame change.
3. **Readable bubbles.** On a white bubble, text bound to `foreground`/`muted`
   must be dark. Apps' StyledText (links, bold) must stay legible.
   `tst_spiderman` pins the bubble's `foreground` = ink.
4. **Bar at the bottom.** The bar's ink edge faces the windows (its top edge
   when the bar is at the bottom). Pinned in `tst_spiderman`.
5. **Startup and a missing frame.** With `frame` null (before packs load, or a
   mode setting a role to null), `ModeFrame` draws nothing but still shows its
   content, and `foreground` falls back to the `textColor` hint. Pinned in
   `tst_frames`.

---

## File structure

| File | Job |
|---|---|
| `core/lib/modes.js` | + `FRAME_ROLES` (the role list every Normal must define) |
| `core/ModeDef.qml` | + `frames`, `style` |
| `core/Mode.qml` | + `frame(role)`, `style(key)` |
| `core/Frame.qml` (new) | base type of every frame: hints in, `foreground`/`muted`/`extraHeight` out |
| `core/ModeFrame.qml` (new) | what components place: loads the mode's frame behind its children |
| `core/ModeTitle.qml` (new) | a heading: `title` frame plus text in `Theme.titleFont` |
| `core/Theme.qml` | `radius`, `titleFont` from `Mode.style` |
| `modes/normal/Plain.qml` (new) | Normal's frame for every role: draws the hints |
| `modes/normal/ModePack.qml` | + `frames`, `style` |
| `modes/spiderman/{ComicBar,ComicPanel,Bubble,Pill,TitleStrip,ComicCard,ComicButton,Scrim,Halftone}.qml` (new) | the comic frames |
| `modes/spiderman/art/halftone.svg` + `.png`, `fonts/Bangers-Regular.ttf` + `OFL.txt` (new) | art and lettering |
| `modes/spiderman/ModePack.qml` | + `frames` for every role, `style`, the font |
| `tests/tst_frames.qml`, `tests/frames_test.sh` (new) | seam tests; "every surface uses a frame" guard |
| components (Tasks 3–6) | backgrounds → `ModeFrame`, headings → `ModeTitle` |
| `docs/core.md`, `docs/modes/spiderman.md` | the seam, round 2 |

**Frame roles** (`FRAME_ROLES`, in this order): `bar`, `panel`, `bubble`,
`osd`, `pill`, `title`, `card`, `button`, `scrim`.
- `panel`: any floating window's frame, small or big.
- `card`: an inner box that stands out (overview workspace, switcher item,
  stat card).
- `button`: a round or standalone action button (power ring).
- `scrim`: the dimmed backdrop behind full-screen views.

---

### Task 1: The drawing seam (core + Normal)

**Files:**
- Modify: `core/lib/modes.js`, `core/ModeDef.qml`, `core/Mode.qml`, `core/Theme.qml`, `modes/normal/ModePack.qml`, `modes/normal/qmldir`
- Create: `core/Frame.qml`, `core/ModeFrame.qml`, `core/ModeTitle.qml`, `modes/normal/Plain.qml`
- Test: `tests/tst_frames.qml` (new)

**Interfaces:**
- Produces:
  - `M.FRAME_ROLES: string[]`.
  - `ModeDef.frames: var` (role → Component whose root is a `Frame`; undefined = Normal's, null = nothing).
  - `ModeDef.style: var` (`{ radius: int, titleFont: string, titleWeight: int }`; each key falls back to Normal's).
  - `Mode.frame(role: string): Component` (`M.resolve(defs, current, "frames", role) ?? null`).
  - `Mode.style(key: string): var` (`M.resolve(defs, current, "style", key)`).
  - `Frame` (Item) properties:
    - set by ModeFrame: `role: string`, `active: bool`, `urgent: bool`, `filled: bool`
    - hints: `radius: real`, `color: color`, `borderColor: color`, `borderWidth: real`, `textColor: color`, `mutedColor: color`
    - outputs: `foreground: color` (default `textColor`), `muted: color` (default `mutedColor`), `extraHeight: int` (default 0)
  - `ModeFrame` (Item): the same role/state/hint properties plus:
    - `frame: Component` (default `Mode.frame(role)`; tests set it directly)
    - `readonly foreground`, `readonly muted`, `readonly extraHeight` (from the loaded frame, else `textColor`, `mutedColor` and 0)
    - `default property` = its own children, drawn above the frame
    - hint defaults: `radius: Theme.radius`, `color: Theme.base`, `borderColor: Theme.overlay`, `borderWidth: 1`, `textColor: Theme.text`, `mutedColor: Theme.subtext`
  - `ModeTitle` (Item):
    - `text: string`, `pixelSize: int` (default 14)
    - `readonly color: color` (= its frame's `foreground`)
    - implicit size from the text plus the frame's padding
  - `Theme.radius` (`Mode.style("radius") ?? 10`), `Theme.titleFont` (`?? Theme.fontFamily`), `Theme.titleWeight` (`?? Font.DemiBold`).

- [ ] **Step 1: Write the failing tests** in `tests/tst_frames.qml`. Build
  `Plain` and `ModeFrame` from source with `qs.core` rewritten to `../core`, the
  same way `tst_spiderman.pack()` does. `ModeFrame` references `Mode` and
  `Theme`: give the test copy explicit hint values and `frame`, so neither is
  read.

```qml
function test_normalDefinesEveryRole() {   // pack(): normal ModePack from source
    const f = normalPack().frames;
    for (const role of M.FRAME_ROLES) verify(f[role] !== undefined, role);
    compare(f.title, null);                // Normal's titles are plain text
}
function test_framesFallBackPerRole() {
    const defs = { normal: { frames: { panel: "N", bar: "B" } }, x: { frames: { bar: "X" } } };
    compare(M.resolve(defs, "x", "frames", "panel"), "N");
    compare(M.resolve(defs, "x", "frames", "bar"), "X");
}
function test_normalStyle() {
    compare(normalPack().style.radius, 10);
    compare(normalPack().style.titleFont, "Inter");
}
function test_plainDrawsHints() {           // Plain with radius 7, color "#123456", borderColor "#abcdef", borderWidth 2
    const p = plain({ radius: 7, color: "#123456", borderColor: "#abcdef", borderWidth: 2, textColor: "#ffffff" });
    const r = findChild(p, "fill");         // Plain's Rectangle has objectName "fill"
    compare(r.radius, 7); compare(r.color, Qt.color("#123456"));
    compare(r.border.width, 2); compare(r.border.color, Qt.color("#abcdef"));
    compare(p.foreground, Qt.color("#ffffff")); compare(p.extraHeight, 0);
}
function test_nullFrameStillShowsContent() {   // ModeFrame { frame: null; textColor: "#010203"; Item { objectName: "kid" } }
    const m = modeFrame(null);
    verify(findChild(m, "kid").visible);
    compare(m.foreground, Qt.color("#010203")); compare(m.extraHeight, 0);
}
function test_frameSwapKeepsChildren() {       // same ModeFrame, frame Plain → null → Plain
    const m = modeFrame(plainComponent); const kid = findChild(m, "kid");
    m.frame = null; m.frame = plainComponent;
    compare(findChild(m, "kid"), kid); verify(m.children.indexOf(kid) !== -1 || kid.parent !== null);
}
```

- [ ] **Step 2: Run, expect FAIL.**
  Run: `QML_XHR_ALLOW_FILE_READ=1 /usr/lib/qt6/bin/qmltestrunner -input tests/tst_frames.qml`
  Expected: FAIL (`FRAME_ROLES` undefined, `Plain.qml` missing).

- [ ] **Step 3: Implement.**
  - `FRAME_ROLES` in `modes.js`.
  - `frames` and `style` on ModeDef, with comments in the style of the existing
    keys.
  - `Mode.frame` and `Mode.style`.
  - `Frame.qml` as above, with a header comment giving the contract: background
    only, no input or focus; hints are what Normal draws and a mode may ignore
    them.
  - `ModeFrame.qml`:
    - a `Loader` at `z: -1` filling the item, its `item`'s role, state and
      hints bound to the ModeFrame's
    - children through `default property alias` onto an `Item` filling it at
      z 0
  - `ModeTitle.qml`: a `ModeFrame { role: "title" }` holding a `Text` in
    `Theme.titleFont`/`titleWeight`, coloured `foreground`, with
    `textFormat: Text.PlainText`.
  - `Plain.qml`: one `Rectangle { objectName: "fill" }` filling the frame,
    drawn from the hints.
  - Normal pack:
    - `frames: { bar, panel, bubble, osd, pill, card, button, scrim: plain, title: null }`
    - `style: ({ radius: 10, titleFont: "Inter", titleWeight: Font.DemiBold })`
    - `Plain` added to `modes/normal/qmldir`.
  - Theme: replace the `radius: 10` constant with the style lookup, and add
    `titleFont` and `titleWeight`.

- [ ] **Step 4: Run, expect PASS**, then the whole suite and qmldir.
  Run: the three commands under Global Constraints.
  Expected: all pass (previous 543 + new), `qmldir: ok`.

- [ ] **Step 5: Commit** — `feat(modes): frames and style, a seam for how surfaces are drawn`.

### Task 2: Spider-Man's frames, lettering and halftone

**Files:**
- Create in `modes/spiderman/`:
  - frames: `Halftone.qml`, `ComicBar.qml`, `ComicPanel.qml`, `Bubble.qml`, `Pill.qml`, `TitleStrip.qml`, `ComicCard.qml`, `ComicButton.qml`, `Scrim.qml`
  - `qmldir`
  - art: `art/halftone.svg`, `art/halftone.png`
  - font: `fonts/Bangers-Regular.ttf`, `fonts/OFL.txt`
- Modify: `modes/spiderman/ModePack.qml`, `tests/tst_spiderman.qml`, `tests/install_test.sh`

**Interfaces:**
- Consumes: `Frame`, `FRAME_ROLES`, and `Theme.ink`/`highlight` (Task 1, round 1).
- Produces: `frames` for all 9 roles (none undefined or null), and
  `style: { radius: 0, titleFont: <Bangers family>, titleWeight: Font.Normal }`.

What each frame draws. Sizes are tokens at the top of each file. Every frame
draws inside its own bounds, so windows don't clip shadows:
- **`Halftone`** (helper, not a role): `Image { fillMode: Image.Tile; source: "art/halftone.png" }`
  with an `opacity` property, clipped to its parent.
  - The tile is a 7×7 px white dot on transparent, rendered with
    `rsvg-convert -w 7 -h 7 art/halftone.svg -o art/halftone.png`.
  - Start the dots at alpha .12 (the mockup's .18 is loud behind text). The
    value is tunable.
- **`ComicPanel`** (panel, osd): the body is inset 6 px at the right and
  bottom.
  - It has a hard ink shadow filling the 6 px offset.
  - Fill `Theme.base` plus `Halftone`.
  - 3 px `Theme.ink` outline, square corners.
- **`ComicBar`**: `Theme.accent` fill with a 3 px ink edge on the side facing
  the windows. That is the bottom, or the top when `Settings.barPosition === "bottom"`.
  - `foreground: Theme.onAccent`, `muted: Qt.rgba(1,1,1,.8)`.
- **`Bubble`**: a `Shape` that is a rounded box (radius 14) with a tail at the
  bottom left. The tail is 12 px tall, so `extraHeight: 12`.
  - Fill `Theme.text` (white), 3 px ink outline.
  - `urgent` → outline `Theme.urgent`, 4 px.
  - `foreground: Theme.ink`, `muted: Qt.rgba(ink, .72)`.
- **`Pill`**: a parallelogram skewed −12°, inside the bounds, with a 2 px ink
  outline.
  - Fill: `active` → `Theme.highlight`; `filled` → `Theme.surface`; else `Theme.base`.
  - `foreground`: ink when active, else `Theme.text`.
- **`TitleStrip`**: a `Theme.accent` strip filling the title with a 2 px ink
  outline and a 3 px hard ink shadow.
  - `foreground: Theme.onAccent`.
- **`ComicCard`**: fill from the `color` hint, 2 px ink outline, 3 px hard
  shadow.
  - `active` → outline `Theme.highlight`, 3 px.
- **`ComicButton`**: keeps the `radius` hint (a round button stays round),
  fill `Theme.surface`, 3 px ink outline, 4 px hard shadow.
  - `active` → fill `Theme.highlight`, foreground ink.
- **`Scrim`**: `Theme.ink` at the opacity of the `color` hint's alpha, plus
  `Halftone` at .06.

- [ ] **Step 1: Write the failing tests** (add to `tst_spiderman.qml`; build each frame from source with the import rewrite).

```qml
function test_everyRoleIsComic() {
    const f = pack().frames;
    for (const role of M.FRAME_ROLES) verify(f[role] !== undefined && f[role] !== null, role);
}
function test_style() { compare(pack().style.radius, 0); compare(pack().style.titleFont, "Bangers"); }
function test_bubbleIsReadable() {
    const b = frame("Bubble"); compare(b.foreground, Qt.color("#0b0b0f")); verify(b.extraHeight > 0);
}
function test_activePillIsYellowWithInk() {
    const p = frame("Pill", { active: true }); compare(p.foreground, Qt.color("#0b0b0f"));
}
function test_barEdgeFacesWindows() {   // ComicBar exposes `edgeAtTop: bool`, = Settings.barPosition === "bottom"; test sets `barAtBottom` override
    compare(frame("ComicBar", { barAtBottom: true }).edgeAtTop, true);
    compare(frame("ComicBar", { barAtBottom: false }).edgeAtTop, false);
}
function test_fontAndArtShipped() {     // XHR HEAD for fonts/Bangers-Regular.ttf, fonts/OFL.txt, art/halftone.png → 200/length > 0
}
```
`ComicBar` has `property bool barAtBottom: Settings.barPosition === "bottom"`.
The test copy overrides it, since `Settings` isn't available there. `frame()`
must give the frames a stand-in `Theme`: rewrite `qs.core` to a test
directory `tests/stubs/` with a `Theme.qml` singleton and a `Settings.qml`
singleton holding the round-1 Spider-Man colours. Ruling allowed if the
existing test pattern is simpler.
In `install_test.sh`, assert that `modes/spiderman/fonts/Bangers-Regular.ttf`
and `art/halftone.png` are in the installed tree.

- [ ] **Step 2: Run, expect FAIL** (frames undefined, files missing).
- [ ] **Step 3: Implement.**
  - Fetch Bangers and OFL.txt from `https://github.com/google/fonts/tree/main/ofl/bangers`
    (raw files) and check the OFL header.
  - Write `halftone.svg` and render the PNG.
  - Write the frames.
  - In the pack, `readonly property FontLoader bangers: FontLoader { source: Qt.resolvedUrl("fonts/Bangers-Regular.ttf") }`
    and `style.titleFont: bangers.name`, falling back to `"Bangers"` while it
    is loading.
  - Update the header comment, which still says choreographies come in round 2:
    they now come in round 3.
- [ ] **Step 4: Run all suites, expect PASS.**
- [ ] **Step 5: Commit** — `feat(spiderman): comic frames, Bangers lettering, halftone`.

### Task 3: The guard, and the bar

**Files:**
- Create: `tests/frames_test.sh`
- Modify: `components/bar/Bar.qml`, `components/bar/WorkspacePills.qml`, `components/bar/Clock.qml`

**Interfaces:**
- Consumes: `ModeFrame`, `ModeTitle`, `Theme.titleFont`/`titleWeight` (Task 1).

`frames_test.sh` lists every `components/**/*.qml` that contains
`ModeSurface {` and fails for each one that doesn't also contain `ModeFrame`
or `ModeTitle`. It also fails for each file in a `PENDING` array at its top
that does contain them, so stale entries get noticed. It prints `frames: ok`
on success. `PENDING` starts with all 18 ModeSurface files. Each of Tasks 3–6
removes its own files first (RED), then converts them (GREEN). Task 6 ends
with `PENDING=()`.

- [ ] **Step 1:** Write `frames_test.sh` with all 18 files in `PENDING`, then
  remove `components/bar/Bar.qml`. Run `bash tests/frames_test.sh`.
  Expected: FAIL naming `Bar.qml`.
- [ ] **Step 2: Convert.**
  - `Bar.qml`: the background Rectangle becomes
    `ModeFrame { anchors.fill: parent; role: "bar"; borderWidth: 0 }`, with
    hint color `Theme.base` (the default) and radius 0.
  - `WorkspacePills.qml`: each pill's Rectangle becomes `ModeFrame { role: "pill" }`.
    - Hints: `radius: height / 2`; `color:` the old accent, overlay or surface
      expression; `borderWidth: 0`.
    - State: `active: modelData.active`, `filled: modelData.occupied`.
    - The label colour is `foreground`, with Normal's onAccent or subtext
      passed as `textColor`.
    - Keep the width Behavior and the MouseArea as children.
  - `Clock.qml`: the time `Label` uses `font.family: Theme.titleFont` and
    `font.weight: Theme.titleWeight`. In Normal these are Inter DemiBold, the
    same as today.
  - Bar text on the red bar: check each bar item's text colour. Items that
    use `Theme.text` or `Theme.subtext` directly don't follow the frame.
    Expose the bar frame's `foreground`/`muted` to the items. Ruling: through
    a `Bar`-level property the items read, or accept `Theme.text` (white,
    readable on red). Decide by looking, and ledger it.
- [ ] **Step 3:** `bash tests/frames_test.sh` → `frames: ok`. Full suite →
  pass.
- [ ] **Step 4: Install and look** (`./install.sh --no-deps`, restart
  following the safety rules). Use `qs -c vesta ipc call mode set spiderman`
  and `... normal` to check by eye that Normal's bar is unchanged and the
  comic bar is right. Screenshots with `grim` are fine. No key injection.
- [ ] **Step 5: Commit** — `feat(bar): drawn by the mode's frames`.

### Task 4: Panels and their titles

Files (remove each from `PENDING` first; RED, then convert; GREEN):
- `components/quicksettings/Panel.qml`
- `components/notifications/HistoryPanel.qml`
- `components/specials/AppMenu.qml`, `components/specials/LayoutPicker.qml`
- `components/overview/AltTab.qml`
- `components/launcher/Spotlight.qml`
- `components/settings/SettingsWindow.qml`
- `components/sysmon/SysmonWindow.qml`
- `components/wallpaper/PickerWindow.qml`
- `components/phone/PhoneCentre.qml`

Plus the menus drawn inside panels, which look like panels:
`launcher/ActionsMenu.qml`, `sysmon/KillMenu.qml`.

**Interfaces:** Consumes `ModeFrame`/`ModeTitle` (Task 1).

- [ ] **Step 1:** Remove these files from `PENDING`. `bash tests/frames_test.sh`
  → FAIL listing them.
- [ ] **Step 2: Convert each frame Rectangle** (the outer one under the
  ModeSurface, or the menu's own box) into `ModeFrame { role: "panel"; … }`.
  - Its exact radius, colour, border width and border colour become hints.
  - Its other properties (focus, `Keys`, children, ids) stay on the ModeFrame.
  - Where a panel's frame is an `Item` (PickerWindow) or the phone's
    `PhoneBody`, find the Rectangle that draws its outer box and convert that.
- [ ] **Step 3: Convert the headings to `ModeTitle`**:
  - "Quick settings" (`Panel.qml`)
  - "Notifications" (`HistoryPanel.qml`)
  - each section title (`settings/Section.qml`)
  - "Wallpaper settings" (`wallpaper/SettingsView.qml`)
  - "Keep these settings?" (`settings/ConfirmDisplays.qml`)
  - "Keys" (`wallpaper/KeysHelp.qml`)
  - `box.title` (`settings/BarLayoutEditor.qml`)

  Keep each title's pixel size. Where a heading sits in a row with other text
  (the date beside "Quick settings"), the ModeTitle takes the heading's place
  in the row. In Spider-Man the strip spans only the text and its padding,
  never the row.
- [ ] **Step 4:** frames_test → ok. Full suite → pass. Install. Toggle the
  mode by IPC and look at each panel in both modes. Ask the user to open the
  ones that need keys or clicks (Alt+Tab, specials).
- [ ] **Step 5: Commit** — `feat(panels): drawn by the mode's frames, headings in the mode's lettering`.

### Task 5: Notifications are speech bubbles

**Files:** `components/notifications/Card.qml`,
`components/notifications/Popups.qml` (remove from `PENDING`),
`components/notifications/HistoryItem.qml` (if it wraps Card with its own
background).

- [ ] **Step 1:** Remove `Popups.qml` from `PENDING`. frames_test → FAIL.
- [ ] **Step 2: Convert Card.** Its root `Rectangle` becomes `ModeFrame { role: "bubble" }`.
  - Hints: `radius: Theme.radius`, `color: Theme.surface`, `borderWidth: 1`,
    `borderColor:` the urgent-or-overlay expression.
  - `urgent: entry?.urgency === 2`.
  - `implicitHeight: content.implicitHeight + 24 + extraHeight`.
  - The summary colour is `foreground`; the body and age colour is `muted`.
  - Card's existing properties (`entry`, `showAge`, `headerInset`, `age()`,
    `iconSource`) stay on the root, so Popups and HistoryItem keep working
    unchanged.
  - Popups: if it draws anything around the cards (a column background), that
    becomes a frame too. If not, Popups passes because Card is its frame. In
    that case the guard should accept a ModeSurface file whose content is
    `Card`: add `Card {` to the guard's accepted markers and comment why.
- [ ] **Step 3:** frames_test → ok. Suite → pass. `tst_notifs` must still pass
  unchanged.
- [ ] **Step 4:** Install. Send a normal and a critical one
  (`notify-send hi "body <b>bold</b>"`, `notify-send -u critical …`) in both
  modes, and look.
- [ ] **Step 5: Commit** — `feat(notifications): speech bubbles in Spider-Man, drawn by the mode`.

### Task 6: OSD, overview, launcher grid, power, sysmon cards

Files (remove from `PENDING`, which is then empty):
- `components/osd/Osd.qml`: pill → `osd` (hints `radius: height / 2`, …). The
  level bar's fill colour stays `Theme.accent`, and its track radius already
  follows `Theme.radius`.
- `components/overview/OverviewGrid.qml`, `FocusView.qml`: their backdrop →
  `scrim` through `Backdrop.qml`.
  - `WorkspaceCard.qml` → `card`, with `active: selected || dropTarget` and the
    old border expression as the hint.
  - `SwitcherItem.qml` (Alt+Tab items) → `card`.
  - The focus view is replaced in round 5. Dressing it now keeps it from
    looking like Normal until then.
- `components/launcher/AppGrid.qml`: the dim Rectangle → `scrim`.
  - Its search pill (`radius: height / 2`) → `panel` with that radius hint.
    In Spider-Man it goes square; that's fine.
- `components/power/PowerScreen.qml`: background → `scrim`. `Ring.qml`
  buttons → `button`, with `active:` the selected or hovered state, and the
  icon colour = `foreground`.
- `components/sysmon/StatCard.qml` → `card`.

- [ ] **Step 1:** Remove these from `PENDING` (set it to `()`). frames_test →
  FAIL listing them.
- [ ] **Step 2:** Convert, as in Tasks 4–5. Hints are copied exactly.
- [ ] **Step 3:** frames_test → ok. Full suite → pass (`tst_overview`,
  `tst_power`, `tst_osd`, `tst_sysmon` unchanged).
- [ ] **Step 4:** Install.
  - Check by eye in both modes: the OSD (change the volume with `wpctl`, which
    isn't a key) and sysmon (`qs -c vesta ipc call` if one exists).
  - Ask the user to open the overview, Alt+Tab, the app grid and power.
  - Look for leftovers: anything still rounded or soft in Spider-Man.
    `grep -rn "radius: [0-9]" components` lists literal radii that don't
    follow `Theme.radius`. Each gets a ruling: switch it to `Theme.radius`
    (an inner shape that should go square), or keep it (round by meaning:
    avatars, dots, the power ring).
- [ ] **Step 5: Commit** — `feat(modes): every surface drawn by the mode — OSD, overview, launcher, power, sysmon`.

### Task 7: Docs and the hands-on check

**Files:** `docs/core.md` (a "Frames and style" section next to
choreographies: roles, hints, `ModeTitle`, how a new mode adds a look, the
guard test), `docs/modes/spiderman.md` (round 2 under "What it changes"; "Not
yet" updated), `docs/components/*.md` only where a doc describes a
component's look in a way that is now mode-dependent.

- [ ] **Step 1:** Write the docs. Every claim must match the code; quote the
  role list from `FRAME_ROLES`.
- [ ] **Step 2:** Full suite, qmldir, install and frames tests → all pass.
- [ ] **Step 3: Commit** — `docs(spiderman): round 2 guide, frames seam`.
- [ ] **Step 4:** Final whole-branch review. Then the user's hands-on check of
  every part in both modes, before any merge.

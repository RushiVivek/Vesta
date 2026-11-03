# Phone, Round 3 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The last four phone apps, **Calculator**, **Clipboard** (cliphist history that replaces cursor-clip, SUPER+V), **Camera** (screenshots and screen recording) and **Gallery** (the shots and recordings), plus a number key for each app on the home screen.

**Architecture:** Same split as rounds 1–2. Pure logic in `services/lib/calc.js`, `clipboard.js`, `capture.js` (unit-tested). Live state in services `Calculator`, `Clipboard`, `Screenshots`, `Recorder`, `Gallery`. Each app is a folder under `components/phone/` that reads its service. Pasting and screenshots need the phone out of the way first, so `PhonePanel` gains a way to let go of the keyboard for a paste and to say when the middle phone has finished disappearing.

**Tech Stack:** Quickshell 0.3.2 (`Process` incl. `signal()` and stdin, `FileView`), Qt `qmltestrunner`, `cliphist`, `wl-clipboard`, `wl-clip-persist`, `wtype`, `grim`, `slurp`, `gpu-screen-recorder`, `ffmpeg`, `gio`, `notify-send`.

**Spec:** `docs/superpowers/specs/2026-11-02-phone-design.md` (round 3 = "Gallery, Camera, Clipboard, Calculator"; see its Clipboard / Camera / Gallery / Calculator sections and Anti-goals). Round 2 plan for conventions: `docs/superpowers/plans/2026-11-03-phone-round2.md`.

## Global Constraints

- App ids (added to `APPS` in `services/lib/phone.js`): `"gallery"`, `"camera"`, `"clipboard"`, `"calculator"`. Home-screen order (`PhoneBody.apps`): Music, Clock, Calendar, Weather, Notes, Gallery, Camera, Clipboard, Calculator, Phone. Glyphs (Material Design Icons in the Nerd Font; check each renders): Gallery `0xF02F9` image-multiple, Camera `0xF0100` camera, Clipboard `0xF0147` clipboard-text, Calculator `0xF00EC` calculator. Tints: Gallery `#c46bd6`, Camera `#7a8899`, Clipboard `#5bbf6a`, Calculator `#f08a4b`.
- Copy: app names `Gallery`, `Camera`, `Clipboard`, `Calculator`. Camera tabs `Screenshot` / `Record`; shot buttons `Screen` / `Region` / `Window`; record targets `Screen` / `Region`, switches `Microphone` / `Desktop audio`, buttons `Start recording` / `Stop`. Empty states: Gallery `No screenshots or recordings yet`, Clipboard `Clipboard is empty` (filter with no match: `Nothing matches`). Clear-all confirm: `Clear all` then `Tap again to clear everything`. Gallery delete confirm: `Delete` then `Tap again to move it to the trash`. Calculator errors: `Can't divide by 0`, `Too big`, `Can't read that`.
- **Clipboard watchers** (Clipboard service, started when the shell starts and `phone` is in `Registry.components`): `["wl-paste", "--watch", "cliphist", "store"]` and `["wl-clip-persist", "--clipboard", "regular"]`. Each is restarted 2 s after it exits; after 5 exits within 60 s it stays down and logs once with `console.warn`. These are the only things allowed to run while the phone is closed (spec anti-goal).
- **cliphist commands:** list `["cliphist", "list", "-preview-width", "200"]` (lines `<id>\t<preview>`; images look like `[[ binary data 245 KiB png 1920x1080 ]]`); copy `["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", id]`; delete `["sh", "-c", 'printf "%s\\n" "$1" | cliphist delete', "sh", line]` (the full `id\tpreview` line); clear `["cliphist", "wipe"]`; image thumbnail `["sh", "-c", 'mkdir -p -- "$(dirname "$2")" && cliphist decode "$1" > "$2"', "sh", id, path]` with path `~/.cache/vesta/clip/<id>.<png|jpg|…>` (decoded only for rows on screen; the folder is emptied on clear). The list is read when the app opens and after each copy / delete / clear, never on a timer.
- **Paste** (click an item): copy it; then the phone lets go with action `"paste"` (middle: closes; docked: hands the keyboard back to `PhonePanel.prev`); then wait until focus is back — middle: `PhonePanel.centreDrawn` is false, then 120 ms; docked: `Windows.active === prev`, checked for up to 1000 ms. Only then send the key with `wtype`, chosen by the **active window's class**: terminals get `["wtype", "-M", "ctrl", "-M", "shift", "-k", "v", "-m", "shift", "-m", "ctrl"]`, everything else `["wtype", "-M", "ctrl", "-k", "v", "-m", "ctrl"]`. If focus isn't back in time, nothing is typed (the item stays copied). **Enter = copy**, then let go the same way, no key sent.
- Terminal classes (case-insensitive, exact): `kitty`, `alacritty`, `foot`, `footclient`, `org.wezfurlong.wezterm`, `com.mitchellh.ghostty`, `org.kde.konsole`, `konsole`, `gnome-terminal-server`, `org.gnome.console`, `org.gnome.ptyxis`, `xterm`, `urxvt`, `st`, `st-256color`, `com.gexperts.tilix`, `terminator`, `rio`, `wezterm`.
- **Screenshots:** file `<folder>/Screenshot_YYYY-MM-DD_HH-MM-SS.png` (local time; `-2`, `-3` on a clash). Folder = `Settings.screenshotsFolder` or `~/Pictures/Screenshots`, made with `["mkdir", "-p", "--", dir]` first. Screen = `["grim", "-o", focusedMonitorName, file]`; Region = `["slurp", "-d"]` → `["grim", "-g", geometry, file]`; Window = `["slurp", "-r"]` fed the visible windows' rectangles on stdin (one `x,y wxh title` line each, global logical coordinates, only windows on each monitor's active workspace) → `["grim", "-g", geometry, file]`. slurp exiting non-zero (Esc) = cancelled: nothing saved, nothing shown. After saving: `["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", file]` and `["notify-send", "-a", "Vesta", "-i", file, "Screenshot saved", basename]`.
- **The phone before a shot:** in the middle, it closes and the shot waits for `PhonePanel.centreDrawn` to go false plus 120 ms. Docked, it stays as it is and is in the shot (user decided).
- **Recording:** file `<folder>/Recording_YYYY-MM-DD_HH-MM-SS.mp4`, folder `Settings.recordingsFolder` or `~/Videos/Recordings` (mkdir first). Screen: `["gpu-screen-recorder", "-w", focusedMonitorName, "-f", "60", "-c", "mp4", "-o", file]`; Region: `["slurp", "-d", "-f", "%wx%h+%x+%y"]` → `-w region -region <geometry>` instead of the monitor. Audio: `Settings.recordDesktop` adds `"-a", "default_output"`, `Settings.recordMic` adds `"-a", "default_input"`, both = one `"-a", "default_output|default_input"`. A middle phone closes first (as for shots); a docked phone stays (it's the user's pin). Stop = `process.signal(2)` (SIGINT, so the file is finished). Exit 0 → `["notify-send", "-a", "Vesta", "Recording saved", basename]`; other exits → `notify-send -u critical "Recording failed"` with the last stderr line.
- **Recording chip:** while `Recorder.recording`, the bar clock item shows a red pill before the time with `●` and elapsed `m:ss` (`h:mm:ss` from an hour); click stops. A 1 s timer runs only while recording.
- **Gallery:** lists both folders with `["sh", "-c", 'for d in "$1" "$2"; do [ -d "$d" ] && find "$d" -maxdepth 1 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" -o -iname "*.mp4" -o -iname "*.mkv" -o -iname "*.webm" \) -printf "%T@\\t%p\\0"; done', "sh", shotsDir, recsDir]`, newest first, at most 300. Read when the app opens and after `Screenshots.saved` / `Recorder.saved`. Video thumbnails: `["ffmpeg", "-v", "error", "-y", "-ss", "1", "-i", path, "-frames:v", "1", "-vf", "scale=360:-2", thumb]` into `~/.cache/vesta/thumbs/<Qt.md5(path + mtime)>.jpg`, one ffmpeg at a time, only for rows on screen; videos shorter than 1 s retry once with `-ss 0`. Copy: image `["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", path]` (non-PNG with its own mime), video `["wl-copy", "--type", "text/uri-list", "file://" + path]` (percent-encoded). Open `["gio", "open", path]`. Delete `["gio", "trash", "--", path]` after the confirm, never `rm`.
- **Calculator:** own recursive-descent parser in `calc.js`, never `eval` / `Function`. `+ - * /` and `− × ÷`, unary minus, parentheses, decimals (`.5` ok), postfix `%` = ÷100 (`200+10%` = 200.1, plain maths). Results shown to 12 significant digits, trailing zeros and float noise trimmed (`0.1+0.2` → `0.3`), `1e21` and up / below `1e-9` in exponent form. History is this session's only (kept in the `Calculator` service so pinning loses nothing), newest first, at most 50.
- Settings keys (`core/Settings.qml`, alias + adapter like `notesFolder`): `screenshotsFolder` (string, `""`), `recordingsFolder` (string, `""`), `recordMic` (bool, false), `recordDesktop` (bool, true). Settings → Phone gains a `Camera` section with `TextRow`s `Screenshots folder` (placeholder `~/Pictures/Screenshots`) and `Recordings folder` (placeholder `~/Videos/Recordings`), and `~` expands like `notesFolder` does.
- `components/phone/deps` gains `cliphist wl-clipboard wl-clip-persist wtype grim slurp gpu-screen-recorder` (all in the Arch repos).
- Every command is an argv list; paths, ids, clipboard lines and geometry go in as arguments (`sh -c` with `"$1"` is fine), never spliced into a shell string.
- Live tests: as rounds 1–2 (lock check before injected keys, a focused throwaway `kitty --class vesta-sink` as the paste target, never two `qs -c vesta` instances). Never `cliphist wipe` or delete the user's history: test delete/clear against a throwaway `-db-path` or only on items the test copied. Gallery delete tests use a file the test created. cursor-clip stays running until the user removes it; while both run, both store and persist (harmless duplication).
- Repo conventions: small files with a header comment, `qmldir` in every folder (app subfolders listed with their prefix), components import only `qs.core` / `qs.services`, `scripts/test.sh` and `scripts/smoke.sh` pass after every task.

## Review Focus

1. **Paste lands in the wrong place or too early:** clicking an item while the window you came from has closed, or on another workspace, must type nothing rather than paste into whatever got focus. The paste key for a terminal is Ctrl+Shift+V by its class, not its title. → `test_pasteKey` (Task 3) plus `test_pasteTarget` (Task 3): `pasteTarget(prev, live)` returns `""` when prev is gone.
2. **cliphist output oddities:** previews with tabs inside, empty lines, a trailing newline, non-UTF-8 binaries shown as `[[ binary data … ]]` of every image type, and ids that aren't numbers; the filter matches text case-insensitively and `image` matches image rows. → `test_parseList`, `test_filter` (Task 3).
3. **Cancelled or failed captures:** Esc in slurp, grim failing, a folder that can't be made, `gpu-screen-recorder` exiting at once (no GPU access). No half-written notification, and the recording chip disappears. → `test_recorderArgs` and the live cancel check (Task 5).
4. **Calculator input people actually type:** `2(3)`, `5--2`, `3+`, `()`, `1/0`, `0/0`, `.`, `50%%`, very long digit strings, spaces, `x`/`X` for ×. Each gives a value or an error, never NaN, Infinity or a thrown exception on screen. → `test_errors` (Task 2).
5. **File names with spaces, quotes, `$`, newlines** in the screenshot/recording folders or Gallery files: listing, thumbnails, copy, open and trash still act on the right file. → `test_parseGallery` with such names (Task 6) and the argv-only rule.

---

### Task 1: Plumbing: app ids, paste hand-back, the phone out of the way, settings

**Files:**
- Modify: `services/lib/phone.js` (`APPS`; `handsBack("paste")`), `services/PhonePanel.qml`, `components/phone/PhoneCentre.qml`, `core/Settings.qml`, `components/settings/PhonePage.qml`, `components/phone/deps`
- Test: `tests/tst_phone.qml`

**Interfaces:**
- Produces (`phone.js`): `appOf` accepts the four new ids; `handsBack("paste") === true`.
- Produces (`PhonePanel`): `centreDrawn: bool` (set by PhoneCentre from its `Linger.active`), `letGo()` — applies `P.close(state())` with action `"paste"` (middle closes, docked hands the keyboard back to `prev`), `cameraTab: string` (`"shot"` default, like `clockTab`).
- Produces (Settings): `screenshotsFolder`, `recordingsFolder`, `recordMic`, `recordDesktop` as in Global Constraints.

- [ ] **Step 1: Write the failing tests** in `tst_phone.qml`

```qml
function test_round3Apps() {
    for (const a of ["gallery", "camera", "clipboard", "calculator"])
        compare(P.appOf(a), a);
}
function test_pasteHandsBack() {
    verify(P.handsBack("paste"));
    verify(!P.handsBack("close"));
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_phone|FAIL"`. Expected: FAIL on both.
- [ ] **Step 3: Implement** the `phone.js`, `PhonePanel`, PhoneCentre/Dock/Body, Settings, PhonePage (`Camera` section) and deps changes.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`.
- [ ] **Step 5: Commit** `feat(phone): round 3 app ids, paste hand-back, capture settings`

---

### Task 2: Calculator

**Files:**
- Create: `services/lib/calc.js`, `services/Calculator.qml`, `components/phone/calculator/CalculatorApp.qml`, `components/phone/calculator/qmldir`
- Modify: `components/phone/PhoneBody.qml` (app entry + `Component`), `components/phone/qmldir`
- Test: `tests/tst_calc.qml`

**Interfaces:**
- Produces (`calc.js`): `evaluate(expr: string) -> { ok: true, value: number } | { ok: false, error: string }` (`error` is `""` for input that's merely unfinished, like `3+` or `(`, so the app shows no result rather than an error; `"Can't divide by 0"`, `"Too big"` for ±Infinity, `"Can't read that"` for anything else that doesn't parse, like `2(3)` or `1+a`); `format(n: number) -> string`; `pretty(expr: string) -> string` (shows `*` `/` `-` as `×` `÷` `−`).
- Produces (`Calculator` service): `expr: string`, `history: [{ expr, result }]`, `press(key: string)` (`"0"`–`"9"`, `"."`, `"+"`, `"−"`, `"×"`, `"÷"`, `"("`, `")"`, `"%"`, `"C"` clear, `"⌫"` back, `"="`), `reuse(i: int)` (sets `expr` to `history[i].expr`). `"="` with an ok result pushes `{ expr, result }` and sets `expr` to the result.

- [ ] **Step 1: Write the failing tests** in `tst_calc.qml`

```qml
function test_basics() {
    compare(C.evaluate("1+2*3").value, 7);
    compare(C.evaluate("(1+2)×3").value, 9);
    compare(C.evaluate("10÷4").value, 2.5);
    compare(C.evaluate("−3+5").value, 2);
    compare(C.evaluate("2*-3").value, -6);
    compare(C.evaluate(".5+1").value, 1.5);
    compare(C.evaluate("50%").value, 0.5);
    compare(C.evaluate("200+10%").value, 200.1);
    compare(C.evaluate(" 7 x 6 ").value, 42);
}
function test_format() {
    compare(C.format(C.evaluate("0.1+0.2").value), "0.3");
    compare(C.format(1 / 3), "0.333333333333");
    compare(C.format(1e21), "1e+21");
    compare(C.format(-0), "0");
    compare(C.pretty("2*3-1/4"), "2×3−1÷4");
}
function test_errors() {
    compare(C.evaluate("3+").error, "");
    compare(C.evaluate("(").error, "");
    compare(C.evaluate("").error, "");
    compare(C.evaluate("1/0").error, "Can't divide by 0");
    compare(C.evaluate("0/0").error, "Can't divide by 0");
    compare(C.evaluate("9".repeat(400)).error, "Too big");
    compare(C.evaluate("2(3)").ok, false);
    compare(C.evaluate("()").ok, false);
    compare(C.evaluate("50%%").value, 0.005);
    compare(C.evaluate("5--2").value, 7);
    compare(C.evaluate("1+a").ok, false);
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "Calc|FAIL"`. Expected: FAIL (`calc.js` missing).
- [ ] **Step 3: Implement** `calc.js` (tokenise, then `expr := term (('+'|'-') term)*`, `term := unary (('*'|'/') unary)*`, `unary := '-' unary | postfix`, `postfix := primary '%'*`, `primary := number | '(' expr ')'`; running out of tokens mid-rule = unfinished), the service, and the app: display (pretty expr, live result under it in dim text, error in `Theme.urgent`), a 5×4 keypad `C ⌫ ( )` / `7 8 9 ÷` / `4 5 6 ×` / `1 2 3 −` / `0 . % +` plus a wide `=`, and the history list above the display (tap to reuse). Keys (`handleKey` via `event.text` / key): digits, `.`, `+ - * / x %`, `( )`, Backspace, Enter/`=` equals, Delete clears. `keyHints`: `"Type to calculate · Enter = · Del clear"`.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`, then `qs -c vesta ipc call phone open calculator` in a live install: tap `1 + 2 × 3 =` shows `7` and a history row.
- [ ] **Step 5: Commit** `feat(phone): Calculator app`

---

### Task 3: Clipboard service

**Files:**
- Create: `services/lib/clipboard.js`, `services/Clipboard.qml`
- Modify: `components/phone/Main.qml` (start the service with the shell, like `Alarms.loaded`)
- Test: `tests/tst_clipboard.qml`

**Interfaces:**
- Produces (`clipboard.js`): `parseList(out: string) -> [{ id: string, line: string, text: string, image: null | { size: string, type: string, w: int, h: int } }]` (order kept: cliphist lists newest first; only lines whose id is all digits); `filter(items, query: string) -> items` (case-insensitive substring of `text`; the word `image` also matches images; `""` = all); `isTerminal(appClass: string) -> bool`; `pasteKey(appClass: string) -> string[]` (the wtype argv); `pasteTarget(prev: string, live: string[]) -> string` (prev if still open, else `""`); `thumbPath(cacheDir: string, item) -> string` (`<cacheDir>/<id>.<type>`, `""` for text).
- Produces (`Clipboard` service): `items`, `refresh()`, `copy(id)`, `paste(id)`, `copyAndLeave(id)` (Enter), `remove(item)`, `clear()`, `thumb(item) -> string` (file URL once decoded, else `""` and queues the decode), `busy: bool`.
- Consumes: `PhonePanel.letGo()`, `PhonePanel.centreDrawn`, `PhonePanel.prev`, `Windows.active`, `Windows.list`.

- [ ] **Step 1: Write the failing tests** in `tst_clipboard.qml`

```qml
function test_parseList() {
    const out = "12\thello\tworld\n11\t[[ binary data 245 KiB png 1920x1080 ]]\n\nx\tjunk\n9\t[[ binary data 3 KiB jpeg 64x48 ]]\n";
    const l = Cl.parseList(out);
    compare(l.map(i => i.id), ["12", "11", "9"]);
    compare(l[0].text, "hello\tworld");
    compare(l[0].line, "12\thello\tworld");
    compare(l[0].image, null);
    compare(l[1].image, { size: "245 KiB", type: "png", w: 1920, h: 1080 });
    compare(l[2].image.type, "jpeg");
    compare(Cl.parseList(""), []);
}
function test_filter() {
    const l = Cl.parseList("3\tHello There\n2\t[[ binary data 1 KiB png 2x2 ]]\n1\tbye\n");
    compare(Cl.filter(l, "").length, 3);
    compare(Cl.filter(l, "hello").map(i => i.id), ["3"]);
    compare(Cl.filter(l, "IMAGE").map(i => i.id), ["2"]);
    compare(Cl.filter(l, "zzz"), []);
}
function test_pasteKey() {
    compare(Cl.pasteKey("kitty"), ["wtype", "-M", "ctrl", "-M", "shift", "-k", "v", "-m", "shift", "-m", "ctrl"]);
    compare(Cl.pasteKey("Alacritty"), Cl.pasteKey("kitty"));
    compare(Cl.pasteKey("com.mitchellh.ghostty"), Cl.pasteKey("kitty"));
    compare(Cl.pasteKey("zen"), ["wtype", "-M", "ctrl", "-k", "v", "-m", "ctrl"]);
    compare(Cl.pasteKey(""), Cl.pasteKey("zen"));
    verify(!Cl.isTerminal("kittyish"));
}
function test_pasteTarget() {
    compare(Cl.pasteTarget("0xa", ["0xa", "0xb"]), "0xa");
    compare(Cl.pasteTarget("0xc", ["0xa"]), "");
    compare(Cl.pasteTarget("", ["0xa"]), "");
}
function test_thumbPath() {
    const l = Cl.parseList("7\t[[ binary data 1 KiB png 2x2 ]]\n6\ttext\n");
    compare(Cl.thumbPath("/c", l[0]), "/c/7.png");
    compare(Cl.thumbPath("/c", l[1]), "");
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "Clipboard|FAIL"`. Expected: FAIL.
- [ ] **Step 3: Implement** `clipboard.js` and the service: the two watchers with the restart rule, the cliphist commands and the paste sequence exactly as in Global Constraints. For a middle phone the paste target is the window that was active before it opened (Hyprland never moved window focus); check it's still in `Windows.list` before typing. Decoded thumbnails are queued one at a time.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`; reinstall, then `pgrep -af "wl-paste --watch cliphist|wl-clip-persist"` shows both, once each. `wl-copy vesta-test-123 && cliphist list | head -1` shows it.
- [ ] **Step 5: Commit** `feat(phone): Clipboard service with cliphist watchers and paste`

---

### Task 4: Clipboard app and SUPER+V

**Files:**
- Create: `components/phone/clipboard/ClipboardApp.qml`, `components/phone/clipboard/qmldir`
- Modify: `components/phone/PhoneBody.qml`, `components/phone/qmldir`, `components/phone/Main.qml` (header comment lists `phone open clipboard` for SUPER+V)

**Interfaces:**
- Consumes: the `Clipboard` service (Task 3), `Field`, `PillButton`.

- [ ] **Step 1: Build the app**: a filter `Field` at the top that takes the keyboard when the app opens (`placeholder: "Filter"`), the filtered list (text rows: up to 3 lines of the preview; image rows: the thumbnail, at most 120 px tall, with `png · 1920×1080`), a `Clear all` button at the bottom with the two-tap confirm. Click a row = `Clipboard.paste(id)`; a small `×` on the row's right (hover) = `remove`. Keys: typing filters, ↑/↓ pick, Enter = `copyAndLeave` of the picked row, Delete = remove the picked row. `keyHints`: `"Click paste · Enter copy · ↑↓ pick · Del remove"`. `Clipboard.refresh()` on open.
- [ ] **Step 2: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: pass.
- [ ] **Step 3: Live check** (lock check first): bind for the session `hyprctl eval 'hl.bind("SUPER + V", hl.dsp.exec_cmd("qs -c vesta ipc call phone open clipboard"))'` only after telling the user it overrides cursor-clip's bind until they edit their config. Focus a `kitty --class vesta-sink` running `stty -icanon; cat > <scratchpad>/paste.txt`, copy `vesta-paste-test`, open Clipboard, click that row: the file receives `vesta-paste-test` (Ctrl+Shift+V path). Repeat docked. Repeat with the sink closed before clicking: nothing is typed anywhere.
- [ ] **Step 4: Commit** `feat(phone): Clipboard app (SUPER+V)`

---

### Task 5: Screenshots and Recorder services, bar chip

**Files:**
- Create: `services/lib/capture.js`, `services/Screenshots.qml`, `services/Recorder.qml`, `components/bar/RecordingChip.qml`
- Modify: `components/bar/Clock.qml` (a `Row` of `RecordingChip` + the time; the click-to-open stays on the time), `components/bar/qmldir`, `components/phone/Main.qml` (IPC `screenshot(mode: string)` with `screen` / `region` / `window`, and `record()` = start a Screen recording or stop the current one)
- Test: `tests/tst_capture.qml`

**Interfaces:**
- Produces (`capture.js`): `fileName(prefix: string, ext: string, d: Date, taken: string[]) -> string` (`Screenshot_2026-11-03_14-05-09.png`, `-2`… on a clash); `windowRects(wins: [{ x, y, w, h, title, workspace }], shownWorkspaces: int[]) -> string` (slurp `-r` input, one `x,y wxh title` line per window, newlines in titles turned into spaces); `recorderArgs(target: string, geometry: string, file: string, mic: bool, desktop: bool) -> string[]` (`target` = monitor name or `"region"`); `elapsed(ms: int) -> string` (`0:07`, `12:30`, `1:02:03`); `parseGallery(out: string, limit: int) -> [{ path, mtime, video: bool }]` (newest first; Task 6 uses it).
- Produces (`Screenshots`): `take(mode: string)` (`"screen"`, `"region"`, `"window"`), `busy: bool`, `signal saved(string path)`. (`Recorder`): `recording: bool`, `startedAt: real`, `start(target: string)` (`"screen"` or `"region"`), `stop()`, `signal saved(string path)`.
- Consumes: `PhonePanel.centre/close()/centreDrawn`, `Hyprland.focusedMonitor`, `Windows.list` + `Windows.monitorOrigin()`, `Settings.screenshotsFolder/recordingsFolder/recordMic/recordDesktop`.

- [ ] **Step 1: Write the failing tests** in `tst_capture.qml`

```qml
function test_fileName() {
    const d = new Date(2026, 10, 3, 14, 5, 9);
    compare(Ca.fileName("Screenshot", "png", d, []), "Screenshot_2026-11-03_14-05-09.png");
    compare(Ca.fileName("Recording", "mp4", d, ["Recording_2026-11-03_14-05-09.mp4"]), "Recording_2026-11-03_14-05-09-2.mp4");
}
function test_windowRects() {
    const wins = [{ x: 10, y: 20, w: 300, h: 200, title: "a\nb", workspace: 1 },
                  { x: 0, y: 0, w: 5, h: 5, title: "hidden", workspace: 4 }];
    compare(Ca.windowRects(wins, [1, 2]), "10,20 300x200 a b\n");
}
function test_recorderArgs() {
    compare(Ca.recorderArgs("DP-1", "", "/v/r.mp4", false, true),
        ["gpu-screen-recorder", "-w", "DP-1", "-f", "60", "-c", "mp4", "-a", "default_output", "-o", "/v/r.mp4"]);
    compare(Ca.recorderArgs("region", "800x600+10+20", "/v/r.mp4", true, true),
        ["gpu-screen-recorder", "-w", "region", "-region", "800x600+10+20", "-f", "60", "-c", "mp4", "-a", "default_output|default_input", "-o", "/v/r.mp4"]);
    compare(Ca.recorderArgs("DP-1", "", "/v/r.mp4", true, false).indexOf("default_input"), 8);
    compare(Ca.recorderArgs("DP-1", "", "/v/r.mp4", false, false).indexOf("-a"), -1);
}
function test_elapsed() {
    compare(Ca.elapsed(7000), "0:07");
    compare(Ca.elapsed(750000), "12:30");
    compare(Ca.elapsed(3723000), "1:02:03");
    compare(Ca.elapsed(-5), "0:00");
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "Capture|FAIL"`. Expected: FAIL.
- [ ] **Step 3: Implement** `capture.js`, the two services (commands, phone-out-of-the-way and failure rules exactly as in Global Constraints), the chip and the IPC.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`; reinstall; `qs -c vesta ipc call phone screenshot screen` saves a file, copies it (`wl-paste -l` lists `image/png`) and notifies; with the phone open in the middle it isn't in the picture; docked, it is in the picture. `qs -c vesta ipc call phone record`, wait 3 s, call again: chip counts up then goes, an `.mp4` exists and plays. Region shot then Esc in slurp: no file, no notification.
- [ ] **Step 5: Commit** `feat(phone): screenshots and screen recording services, bar recording chip`

---

### Task 6: Camera and Gallery apps

**Files:**
- Create: `services/Gallery.qml`, `components/phone/camera/CameraApp.qml`, `components/phone/camera/qmldir`, `components/phone/gallery/GalleryApp.qml`, `components/phone/gallery/GalleryView.qml`, `components/phone/gallery/qmldir`
- Modify: `components/phone/PhoneBody.qml`, `components/phone/qmldir`
- Test: `tests/tst_capture.qml` (`test_parseGallery`)

**Interfaces:**
- Consumes: `Screenshots`, `Recorder`, `capture.js parseGallery`, `Tabs`, `Switch`, `PillButton`, `PhonePanel.cameraTab`, `PhonePanel.enter("view")`.
- Produces (`Gallery`): `items: [{ path, mtime, video }]`, `refresh()`, `viewing: string` (path shown big), `thumb(item) -> string` (file URL; images are their own file, videos their cached frame once made, else `""` and queued), `copy(path)`, `open(path)`, `trash(path)`. Refreshes on `Screenshots.saved` / `Recorder.saved` only while the Gallery app is open (`wantedBy > 0`, like Weather).

- [ ] **Step 1: Write the failing test** in `tst_capture.qml`

```qml
function test_parseGallery() {
    const out = "100.5\t/s/a b.png\0" + "300\t/r/it's $x.mp4\0" + "200\t/s/new\nline.webp\0" + "junk\0";
    const g = Ca.parseGallery(out, 300);
    compare(g.map(i => i.path), ["/r/it's $x.mp4", "/s/new\nline.webp", "/s/a b.png"]);
    compare(g[0].video, true);
    compare(g[2].mtime, 100.5);
    compare(Ca.parseGallery(out, 1).length, 1);
    compare(Ca.parseGallery("", 300), []);
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "Capture|FAIL"`. Expected: FAIL on `test_parseGallery` only if Task 5 left `parseGallery` unwritten; otherwise it passes at once (fine).
- [ ] **Step 3: Implement** the Gallery service (listing, thumbnail queue, actions as in Global Constraints) and both apps.
  - Camera: `Tabs` `Screenshot` / `Record` bound to `PhonePanel.cameraTab`. Screenshot tab: three big tiles `Screen` / `Region` / `Window` → `Screenshots.take`. Record tab: target chips `Screen` / `Region`, `Switch`es `Microphone` / `Desktop audio` bound to Settings, `Start recording`; while recording, the elapsed time large and `Stop`. Keys: Tab switches tabs; shot tab `S` / `R` / `W`; record tab Space start/stop, `M` / `D` toggle audio. `keyHints` per tab.
  - Gallery: a 3-column grid of square thumbnails (video tiles get a play glyph and their length is not needed), newest first; tap = `Gallery.viewing = path; PhonePanel.enter("view")`. `GalleryView`: the picture fitted (video: its frame + play glyph, tap = open), name and date, `PillButton`s `Copy` / `Open` / `Delete` (two-tap confirm, then back to the grid). Keys: arrows move the pick, Enter views, in the view ←/→ previous/next, `C` copy, `O` open, Delete (twice) trash.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`; live: Camera → Screen shot, then Gallery shows it first; view it, Copy (`wl-paste -l` → `image/png`), Delete twice on a test file → it's in `gio trash --list`, not gone.
- [ ] **Step 5: Commit** `feat(phone): Camera and Gallery apps`

---

### Task 7: Home-screen keys, docs, install

**Files:**
- Modify: `components/phone/HomeScreen.qml` (keys), `components/phone/PhoneBody.qml` (home screen gets `handleKey` / `keyHints` like apps), `docs/components/phone.md`, `docs/core.md`, `docs/ipc.md`
- Test: `tests/tst_phone.qml`

**Interfaces:**
- Produces (`phone.js`): `appForKey(listed: string[], key: string) -> string` — `"1"`…`"9"` open the 1st…9th listed app, `"0"` the 10th; anything else `""`.

- [ ] **Step 1: Write the failing test**

```qml
function test_appForKey() {
    const l = ["music", "clock", "calendar", "weather", "notes", "gallery", "camera", "clipboard", "calculator", "kdeconnect"];
    compare(P.appForKey(l, "1"), "music");
    compare(P.appForKey(l, "9"), "calculator");
    compare(P.appForKey(l, "0"), "kdeconnect");
    compare(P.appForKey(l.slice(0, 9), "0"), "");
    compare(P.appForKey(l, "a"), "");
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_phone|FAIL"`. Expected: FAIL.
- [ ] **Step 3: Implement** `appForKey`; the home screen's icons show their number as a small badge while the phone has the keyboard, and `keyHints` `"1–9, 0 open an app"`.
- [ ] **Step 4: Docs.** `phone.md`: the four apps, their keys, Camera/Gallery folders, the recording chip, the new IPC (`open clipboard`, `screenshot <mode>`, `record`), the SUPER+V bind to add (`qs -c vesta ipc call phone open clipboard`) and **removing cursor-clip**: delete `hl.exec_cmd("cursor-clip --daemon")` from autostart and the old `SUPER + V` line from `binds/applications.lua`; optional Print binds. `core.md`: the new services. `ipc.md`: the new calls. Deps list.
- [ ] **Step 5: Run** `scripts/test.sh && scripts/smoke.sh && bash tests/qmldir_test.sh`. Expected: all pass. Reinstall with `./install.sh --no-deps`, open every app once by number key, `journalctl --user -b | grep -i "vesta.*qml"` (or the shell's log) shows no new QML errors.
- [ ] **Step 6: Commit** `feat(phone): number keys on the home screen; docs(phone): round 3`

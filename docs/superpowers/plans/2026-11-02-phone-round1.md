# Phone, Round 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A `phone` component: a phone that opens in the centre (SUPER+A, the bar's clock or media chip, IPC), can be pinned to the right edge, has a home screen and wallpaper, and ships two apps, **Music** (now playing + synced lyrics) and **Phone** (KDE Connect).

**Architecture:** Pure logic lives in `services/lib/phone.js` (the open/pinned/hidden/focused state machine), `services/lib/media.js` (player pick, progress) and `services/lib/lyrics.js` (tags, LRC, LRCLIB, file URLs), and `services/lib/kdeconnect.js` (device list parsing), all unit-tested. Services hold live state: `PhonePanel` (state + persistence + keyboard hand-back), `Media` (extended, not duplicated), `Lyrics` (finds lyrics for the current track) and `KdeConnect`. The component has two windows, a centred one (`PhoneCentre`) and a docked one (`PhoneDock`), which both host the same `PhoneBody`. All app state lives in services, so swapping windows loses nothing.

**Tech Stack:** Quickshell 0.3.2 (QML, `PanelWindow`, `Process`, `FileView`, `IpcHandler`, `Quickshell.Services.Mpris`, `Quickshell.Hyprland`), Qt `qmltestrunner`, `ffprobe`, `curl`, `kdeconnect-cli` / `busctl`, `zenity`.

**Spec:** `docs/superpowers/specs/2026-11-02-phone-design.md` (round 1 = "Phone + Music + Phone app").

## Global Constraints

- Component `phone`; IPC target `phone`: `toggle()`, `open(app: string)`, `close()`. Apps: `"home"`, `"music"`, `"kdeconnect"` (unknown names open `"home"`).
- Layer namespaces `vesta-phone` (centre, `WlrLayer.Overlay`, keyboard Exclusive while shown) and `vesta-phone-dock` (right edge, `WlrLayer.Top`, exclusive zone = its width, keyboard `OnDemand`, or `Exclusive` while `focused`).
- Choreography kind `phone`; in Normal `Component { FadeSlide { offset: 40; inDuration: 240; outDuration: 180 } }`.
- Phone size: width 400 px; height `min(monitor height − 2 × 24, 400 × 19.5 / 9)`; docked: same width, full height under the bar with a 12 px margin.
- Keys inside the phone: Esc = back to home, else (docked) hand keyboard back, else (centre) close. Shift+Esc = hide while docked and focused. On the Lyrics view, nothing else is bound.
- Persisted state `~/.local/state/vesta/phone.json`: `{ "pinned": bool, "hidden": bool, "monitor": string }`. Junk = defaults (`false, false, ""`).
- Settings keys (in `core/Settings.qml`): `phoneWallpaper` (string, `""` = follow the desktop wallpaper), `lyricsOnline` (bool, default `true`).
- Lyrics order: tags `SYNCEDLYRICS` → `LYRICS` / `UNSYNCEDLYRICS` / any `LYRICS-<lang>` (case-insensitive) → `<same name>.lrc` beside the file → LRCLIB (only if `Settings.lyricsOnline`). A text with ≥ 1 `[mm:ss(.xx)]` line counts as synced. Cache: `~/.cache/vesta/lyrics/<sha1 of artist|title|album>.json` (`{ "text": string }`, `""` = known to have none).
- LRCLIB: `curl -fsS --proto =https --max-time 10 -A "Vesta shell" --url "https://lrclib.net/api/get?artist_name=…&track_name=…&album_name=…&duration=<rounded s>"`; prefer `syncedLyrics`, else `plainLyrics`; HTTP 404 = none.
- Tags: `["ffprobe", "-v", "quiet", "-show_entries", "format_tags", "-of", "json", path]` (user's files store e.g. `"SYNCEDLYRICS": "[00:06.19] Don't cry…"`).
- Every command is an argv list. Never a shell string with a path, a title or a URL spliced into it.
- Copy: apps `Music`, `Phone`; Music tabs `Now playing` / `Lyrics`; `No lyrics`; `Nothing playing`; Phone app `Ring`, `Send a file`, `Open KDE Connect`, `Not reachable`; settings section `Phone`, rows `Phone wallpaper` (placeholder `Same as the desktop`) and `Fetch lyrics online`; picker key help `Shift+Enter` → `Set as phone wallpaper`.
- The **Queue** tab isn't built: Quickshell 0.3 exposes no MPRIS TrackList API, and the spec only wants it when a player provides one. Docs say so.
- Binds (docs only; the install never edits the user's config): SUPER+A → `qs -c vesta ipc call phone toggle`.
- Live tests: check `pgrep -f '[d]arwan/runtime/lock_shell'` is empty before any injected key; inject keys only while a Vesta layer or a throwaway `kitty --class vesta-sink` holds focus; never leave two `qs -c vesta` instances; ring the phone only once, and say so first.
- Repo conventions: small files with a header comment, `qmldir` in every component folder, components import only `qs.core` / `qs.services`, `scripts/test.sh` and `scripts/smoke.sh` pass after every task.

## Review Focus

1. **Song paths with spaces, `#`, `%` or non-ASCII** in `xesam:url` (`file:///home/u/Music/5%20Seconds%20Of%20Summer/…`): decoded to a real path. Anything not `file://` gives `""` (skip tags and `.lrc`). → `test_fileFromUrl` (Task 2).
2. **LRC oddities**: several stamps on one line (`[00:01.00][00:20.00]text`), `[ar:…]` / `[offset:+500]` headers, `[mm:ss]` without hundredths, 3-digit ms, blank and stamp-only lines, and out-of-order stamps. Each gives sorted lines, with offset applied. → `test_parseLrcOdd` (Task 2).
3. **Track changes while lyrics are being looked up**: a late answer for the previous song never shows on the new one. → `test_trackKey` (Task 2) plus the `Lyrics` service's key check.
4. **A player without position/length, or a stream with length 0**: progress is 0, never NaN, and synced lyrics show as plain text. → `test_progress` (Task 1), `test_lineAt` (Task 2).
5. **Giving the keyboard back when the window you came from has closed**, or when the pinned monitor is unplugged: no focus call to a dead window, and the dock moves to the focused monitor. → `test_handBack`, `test_dockScreen` (Task 3).

---

### Task 1: Media: player pick, position, art and seek

**Files:**
- Create: `services/lib/media.js` (`.pragma library`)
- Modify: `services/Media.qml`
- Test: `tests/tst_media.qml` (pattern: `tests/tst_power.qml`)

**Interfaces:**
- Produces (pure, `media.js`):
  - `pick(players: {dbusName, isPlaying}[], picked: string) -> number`: the index of the player whose `dbusName === picked` if present, else the first playing one, else 0. Returns -1 for an empty list.
  - `progress(position: number, length: number) -> number`: 0..1. Returns 0 when length ≤ 0 or either value is not finite.
  - `clock(seconds: number) -> string`: `"m:ss"`, or `"h:mm:ss"` from an hour up. NaN or negative gives `"0:00"`.
- Produces (`Media` singleton, existing `title`, `artist`, `playing`, `togglePlaying`, `next`, `previous` keep working):
  - `players` (unchanged), `picked: string` (dbusName, in memory only) and `pickPlayer(dbusName: string)`. `player` = `players[M.pick(...)]`. A picked player that disappears falls back to the automatic pick by itself.
  - `album`, `artUrl`, `url` (`player.metadata["xesam:url"] ?? ""`), `length`, `position` (seconds), `canSeek`, `seek(seconds)` (sets `player.position` when `canSeek && positionSupported`).
  - `shuffle`, `loopState`, `toggleShuffle()`, `cycleLoop()` (None → Playlist → Track → None), each a no-op when unsupported.
  - `trackingPosition: bool` (set by whoever shows a position). While it's true and a player is playing, a 250 ms `Timer` calls `player.positionChanged()` so `position` updates (Quickshell doesn't push position on its own).

- [ ] **Step 1: Write the failing tests**

```qml
function test_pick() {
    const ps = [{ dbusName: "a", isPlaying: false }, { dbusName: "b", isPlaying: true }];
    compare(M.pick(ps, ""), 1);
    compare(M.pick(ps, "a"), 0);
    compare(M.pick(ps, "gone"), 1);
    compare(M.pick([{ dbusName: "a", isPlaying: false }], ""), 0);
    compare(M.pick([], "a"), -1);
}
function test_progress() {
    compare(M.progress(30, 120), 0.25);
    compare(M.progress(130, 120), 1);
    compare(M.progress(10, 0), 0);
    compare(M.progress(NaN, 100), 0);
    compare(M.progress(-5, 100), 0);
}
function test_clock() {
    compare(M.clock(84), "1:24");
    compare(M.clock(5), "0:05");
    compare(M.clock(3725), "1:02:05");
    compare(M.clock(NaN), "0:00");
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_media|FAIL"`. Expected: FAIL, `media.js` not found.
- [ ] **Step 3: Implement `media.js`, then extend `Media.qml`** with the properties above. The bar chip and OSD must still read `title`, `artist` and `playing` unchanged.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`.
- [ ] **Step 5: Commit** `feat(media): pick a player, position, art and seek`

---

### Task 2: Lyrics: parsing and the lookup service

**Files:**
- Create: `services/lib/lyrics.js` (`.pragma library`), `services/Lyrics.qml`
- Modify: `core/Settings.qml` (add `lyricsOnline`, default `true`, and `phoneWallpaper`, default `""`, following the `smartCaffeineMedia` alias + adapter pattern)
- Test: `tests/tst_lyrics.qml`

**Interfaces:**
- Produces (pure, `lyrics.js`):
  - `fileFromUrl(url: string) -> string`: a decoded path for `file://` URLs (`decodeURIComponent` on the path part; a malformed escape gives `""`). Anything else gives `""`.
  - `lrcPathFor(path: string) -> string`: the same path with its extension replaced by `.lrc` (`"/a/b.flac"` → `"/a/b.lrc"`, no extension: append). `""` stays `""`.
  - `fromTags(ffprobeJson: string) -> string`: the lyrics text from `format.tags`, keys matched case-insensitively in the Global Constraints order. A synced tag wins over a plain one. Unparseable input gives `""`.
  - `parseLrc(text: string) -> { synced: bool, lines: { t: number /* s, −1 when plain */, text: string }[] }`: stamps `[m+:ss]`, `[m+:ss.x{1,3}]` and `[m+:ss:xx]`. Several stamps on a line give one entry each. `[offset:±ms]` shifts every stamp by −offset/1000 (LRC convention: positive = earlier), clamped ≥ 0. Other `[xx:…]` headers are dropped. Lines are sorted by `t`. Plain text gives `synced: false` and one entry per line with `t: -1`. A blank line in plain text stays (as `""`) to keep verses apart. Stamp-only lines become `""` entries.
  - `lineAt(lines, seconds) -> number`: the index of the last line with `t ≤ seconds`, −1 before the first or when not synced.
  - `lrclibUrl(artist, title, album, length) -> string`: params with `encodeURIComponent`. `album_name` is omitted when empty, and `duration` (rounded) is omitted when ≤ 0. Returns `""` when artist or title is empty.
  - `fromLrclib(json: string) -> string`: `syncedLyrics || plainLyrics || ""`. Junk gives `""`.
  - `trackKey(artist, title, album) -> string`: `artist + "\u001f" + title + "\u001f" + album`, lower-cased and trimmed.
- Produces (`Lyrics` singleton):
  - `lines`, `synced: bool`, `state: "idle" | "looking" | "found" | "none"`, `current: number` (index from `lineAt(lines, Media.position)`).
  - `wanted: bool`: lookups run only while something shows lyrics or now-playing (the Music app sets it). A track change while `wanted` starts a new lookup, keyed by `trackKey`. Each step's answer is dropped if the key moved on.
  - Steps: tags (Process `ffprobe`), `.lrc` (`FileView`, blocking read off), cache (`FileView` on `Paths.cacheDir + "/lyrics/" + Qt.md5(key) + ".json"`; Qt.md5 is fine, it's a file name not security), then LRCLIB. A found or none result from LRCLIB is written to the cache. Tag / `.lrc` results are not cached (they're local).
  - `Settings.lyricsOnline === false` skips the LRCLIB step.

- [ ] **Step 1: Write the failing tests**

```qml
function test_fileFromUrl() {
    compare(L.fileFromUrl("file:///home/u/Music/5%20Seconds%20Of%20Summer/a%23b%25.flac"), "/home/u/Music/5 Seconds Of Summer/a#b%.flac");
    compare(L.fileFromUrl("file:///home/u/M%C3%BAsica/x.flac"), "/home/u/Música/x.flac");
    compare(L.fileFromUrl("https://example.com/a.mp3"), "");
    compare(L.fileFromUrl("file:///bad%E0%A4"), "");
    compare(L.fileFromUrl(""), "");
}
function test_lrcPathFor() {
    compare(L.lrcPathFor("/a/b.c/song.flac"), "/a/b.c/song.lrc");
    compare(L.lrcPathFor("/a/song"), "/a/song.lrc");
    compare(L.lrcPathFor(""), "");
}
function test_fromTags() {
    const j = t => JSON.stringify({ format: { tags: t } });
    compare(L.fromTags(j({ LYRICS: "plain", SYNCEDLYRICS: "[00:01.00] s" })), "[00:01.00] s");
    compare(L.fromTags(j({ lyrics: "plain" })), "plain");
    compare(L.fromTags(j({ "LYRICS-eng": "[00:02.00] e" })), "[00:02.00] e");
    compare(L.fromTags(j({ TITLE: "x" })), "");
    compare(L.fromTags("not json"), "");
}
function test_parseLrc() {
    const r = L.parseLrc("[00:06.19] Don't cry\n[00:10.36] Who'll catch");
    compare(r.synced, true);
    compare(r.lines, [{ t: 6.19, text: "Don't cry" }, { t: 10.36, text: "Who'll catch" }]);
    const p = L.parseLrc("one\n\ntwo");
    compare(p.synced, false);
    compare(p.lines.map(l => l.text), ["one", "", "two"]);
}
function test_parseLrcOdd() {
    const r = L.parseLrc("[ar:Sia]\n[offset:+500]\n[00:20.00][00:01.00]chorus\n[00:05]no hundredths\n[00:07.123]ms\n[00:09.00]\n");
    compare(r.lines.map(l => l.text), ["chorus", "no hundredths", "ms", "", "chorus"]);
    fuzzyCompare(r.lines[0].t, 0.5, 1e-9);
    fuzzyCompare(r.lines[2].t, 6.623, 1e-9);
    compare(L.parseLrc("[offset:+5000]\n[00:01.00]x").lines[0].t, 0);
}
function test_lineAt() {
    const ls = L.parseLrc("[00:01.00]a\n[00:03.00]b").lines;
    compare(L.lineAt(ls, 0.5), -1);
    compare(L.lineAt(ls, 1), 0);
    compare(L.lineAt(ls, 99), 1);
    compare(L.lineAt(L.parseLrc("plain").lines, 5), -1);
}
function test_lrclib() {
    compare(L.lrclibUrl("Sia", "Snow Man", "", 165.4), "https://lrclib.net/api/get?artist_name=Sia&track_name=Snow%20Man&duration=165");
    compare(L.lrclibUrl("", "x", "", 1), "");
    compare(L.fromLrclib(JSON.stringify({ syncedLyrics: "[00:01.00]a", plainLyrics: "a" })), "[00:01.00]a");
    compare(L.fromLrclib(JSON.stringify({ syncedLyrics: null, plainLyrics: "a" })), "a");
    compare(L.fromLrclib("<html>"), "");
}
function test_trackKey() {
    compare(L.trackKey(" Sia ", "Snowman", ""), L.trackKey("sia", "snowman", ""));
    verify(L.trackKey("a", "b", "") !== L.trackKey("a", "b", "c"));
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_lyrics|FAIL"`. Expected: FAIL.
- [ ] **Step 3: Implement `lyrics.js`**, then `Lyrics.qml` and the two Settings keys.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: pass.
- [ ] **Step 5: Live check (no keys).** With fooyin playing `~/Music/Sia/2017 - Everyday Is Christmas (Deluxe Edition)/Sia - Snowman.flac`, a throwaway `qs -p` test file that sets `Lyrics.wanted = true` logs `state: found, synced: true` and a `current` that advances. Don't start it while the user's shell is running a second instance of the same config. Use `qs -p <scratch dir>` with its own `shell.qml` importing the repo's services by path. Then run it with a track that has no tags (or a fake `file:///nonexistent`) and `lyricsOnline` false: `state: none`.
- [ ] **Step 6: Commit** `feat(lyrics): find lyrics in tags, .lrc files or LRCLIB`

---

### Task 3: PhonePanel: state, persistence and keyboard hand-back

**Files:**
- Create: `services/lib/phone.js` (`.pragma library`), `services/PhonePanel.qml`
- Modify: `services/LauncherPanel.qml` (`closeOthers`)
- Test: `tests/tst_phone.qml`

**Interfaces:**
- Produces (pure, `phone.js`). `S = { centre: bool, pinned: bool, hidden: bool, focused: bool, app: string }`:
  - `APPS = ["home", "music", "kdeconnect"]`. `appOf(name) -> string` returns the name if it's listed, else `"home"`.
  - `toggle(s) -> S`:
    - Not pinned: closes when centred (app becomes `"home"`), else opens centred on `"home"`.
    - Pinned and hidden: shows it focused.
    - Pinned, shown, not focused: focuses it.
    - Pinned and focused: unfocuses it (Claude's call: the same key hands the keyboard back).
  - `open(s, app) -> S`: pinned gives `{hidden: false, focused: true, app}`; else `{centre: true, app}`.
  - `close(s) -> S`: centred becomes closed. Pinned gives `focused: false` (never unpins or hides).
  - `esc(s) -> S`: app ≠ home → home. Else pinned → unfocused. Else → closed.
  - `shiftEsc(s) -> S`: pinned and focused → `{hidden: true, focused: false}`, else unchanged.
  - `pin(s) -> S`: `{centre: false, pinned: true, hidden: false, focused: true}`. `unpin(s) -> S`: `{centre: true, pinned: false, hidden: false, focused: false}`.
  - `parseState(text) -> { pinned, hidden, monitor }`: junk or wrong types give the defaults.
  - `handBack(prevAddress: string, liveAddresses: string[]) -> string`: `prevAddress` if it's still live, else `""`.
  - `dockScreen(saved: string, names: string[], focused: string) -> string`: `saved` if connected, else `focused`, else `names[0] ?? ""`.
- Produces (`PhonePanel` singleton): read-only `centre`, `pinned`, `hidden`, `focused`, `app`, `monitor` (the dock's screen name). `showing` (the centre is open and not `waiting`, like `SysmonPanel`). `toggle()`, `show(app)`, `close()`, `back()` (Esc), `hide()` (Shift+Esc), `pin()`, `unpin()`, `goTo(app)` (in-phone navigation). `closedAt`.
  - Opening the centre goes through `LauncherPanel.closeOthers()` + `waiting`, exactly like `SysmonPanel.show()`. Taking focus while docked does too (another panel holding the keyboard must go first).
  - When `focused` turns true, it stores `Hyprland.activeToplevel`'s address (or `Windows.order[0]`) as `prev`. When it turns false (not through a click into a window), it calls `Windows.focus(P.handBack(prev, Windows.list.map(w => w.address)))` if that's non-empty.
  - A click into another window while docked and focused: Hyprland moves focus itself. `PhonePanel` sets `focused = false` on the `activewindow` event (a window got focus while we hold it).
  - Pin state, hidden and monitor are written to `phone.json` (pattern: `LaunchHistory`'s `FileView` + `setText`) on every change, and read at start.
  - `LauncherPanel.closeOthers()` also closes the centred phone and unfocuses the docked one. Include `PhonePanel.centre` / `PhonePanel.focused` in `anyOpen` and `PhonePanel.closedAt` in `lastClosed`.

- [ ] **Step 1: Write the failing tests**

```qml
function s(o) { return Object.assign({ centre: false, pinned: false, hidden: false, focused: false, app: "home" }, o); }
function test_toggleUnpinned() {
    compare(P.toggle(s({})), s({ centre: true }));
    compare(P.toggle(s({ centre: true, app: "music" })), s({}));
}
function test_togglePinned() {
    compare(P.toggle(s({ pinned: true, hidden: true })), s({ pinned: true, focused: true }));
    compare(P.toggle(s({ pinned: true })), s({ pinned: true, focused: true }));
    compare(P.toggle(s({ pinned: true, focused: true })), s({ pinned: true }));
}
function test_open() {
    compare(P.open(s({}), "music"), s({ centre: true, app: "music" }));
    compare(P.open(s({ pinned: true, hidden: true }), "kdeconnect"), s({ pinned: true, focused: true, app: "kdeconnect" }));
    compare(P.open(s({}), "nope"), s({ centre: true }));
}
function test_esc() {
    compare(P.esc(s({ centre: true, app: "music" })), s({ centre: true }));
    compare(P.esc(s({ centre: true })), s({}));
    compare(P.esc(s({ pinned: true, focused: true })), s({ pinned: true }));
    compare(P.shiftEsc(s({ pinned: true, focused: true })), s({ pinned: true, hidden: true }));
    compare(P.shiftEsc(s({ centre: true })), s({ centre: true }));
}
function test_pin() {
    compare(P.pin(s({ centre: true, app: "music" })), s({ pinned: true, focused: true, app: "music" }));
    compare(P.unpin(s({ pinned: true, hidden: true })), s({ centre: true }));
    compare(P.close(s({ pinned: true, focused: true })), s({ pinned: true }));
}
function test_parseState() {
    compare(P.parseState('{"pinned":true,"hidden":false,"monitor":"DP-1"}'), { pinned: true, hidden: false, monitor: "DP-1" });
    compare(P.parseState('{"pinned":"yes"}'), { pinned: false, hidden: false, monitor: "" });
    compare(P.parseState("junk"), { pinned: false, hidden: false, monitor: "" });
}
function test_handBack() {
    compare(P.handBack("0xa", ["0xa", "0xb"]), "0xa");
    compare(P.handBack("0xa", ["0xb"]), "");
    compare(P.handBack("", ["0xb"]), "");
}
function test_dockScreen() {
    compare(P.dockScreen("DP-1", ["eDP-1", "DP-1"], "eDP-1"), "DP-1");
    compare(P.dockScreen("DP-9", ["eDP-1"], "eDP-1"), "eDP-1");
    compare(P.dockScreen("", ["eDP-1"], ""), "eDP-1");
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_phone|FAIL"`. Expected: FAIL.
- [ ] **Step 3: Implement `phone.js`, `PhonePanel.qml`, and the `closeOthers` change.**
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: pass.
- [ ] **Step 5: Commit** `feat(phone): open, pin, hide and keyboard state`

---

### Task 4: The phone: windows, body, home screen, wallpaper

**Files:**
- Create: `components/phone/Main.qml`, `PhoneCentre.qml`, `PhoneDock.qml`, `PhoneBody.qml` (frame, wallpaper, top row with back / pin / hide buttons, app area), `HomeScreen.qml` (clock, date, now-playing strip, app grid), `NowPlayingStrip.qml`, `AppIcon.qml`, `qmldir`, `deps` (`quickshell ffmpeg curl zenity`)
- Modify: `core/lib/registry.js` (`"phone"` in `ALL_COMPONENTS`), `modes/normal/ModePack.qml` (kind `phone`), `docs/core.md` (kind list, `PhonePanel` / `Lyrics` / `Media` lines), `tests/tst_registry.qml`, `tests/install_test.sh` (add `phone` to the loop)

**Interfaces:**
- Consumes: `PhonePanel` (Task 3), `Media` (Task 1), `Wallpaper.current` / `Wallpaper.stillOf(path)`, `Settings.phoneWallpaper`, `Settings.clock24h`.
- Produces: `PhoneBody { property bool docked }`, with an `appComponents: { music: Component, kdeconnect: Component }` map that Tasks 5 and 6 fill in. `HomeScreen` shows an app's icon only when it's in `appComponents` **and** its `available` holds (`kdeconnect` → `KdeConnect.available`, from Task 6. Until then, list only Music).
- Windows:
  - `PhoneCentre`: full-screen layer on the focused monitor, dim `Qt.rgba(0,0,0,0.5)`, `HyprlandFocusGrab` (cleared → `PhonePanel.close()`), visible through `Linger` like `SysmonWindow`. Its `ModeSurface { kind: "phone" }` wraps the phone.
  - `PhoneDock`: `anchors { top; bottom; right }`, `exclusiveZone: width`, `screen` from `P.dockScreen(...)`, visible while `pinned && !hidden`. Its keyboard is `focused ? Exclusive : OnDemand`, and it calls `forceActiveFocus` on the body when `focused` turns true. A click on the dock while unfocused calls `PhonePanel.open(PhonePanel.app)`, so the state machine knows it has the keyboard.
- Wallpaper: `Settings.phoneWallpaper` if non-empty, else `Wallpaper.stillOf(Wallpaper.current)`, cropped (`PreserveAspectCrop`), with a `Qt.rgba(0,0,0,0.25)` overlay. When it's empty or fails to load: `Theme.base`.
- Keys on the body: Esc → `PhonePanel.back()`, Shift+Esc → `PhonePanel.hide()`.

- [ ] **Step 1: Write the failing tests:** in `tst_registry.qml`, `test_phoneIsAComponent` (`R.ALL_COMPONENTS.indexOf("phone") !== -1`). In `install_test.sh`, `phone` is added to the per-component loop.
- [ ] **Step 2: Run** `scripts/test.sh`. Expected: FAIL on both.
- [ ] **Step 3: Implement** the files above. Every file is listed in `components/phone/qmldir`, except `Main.qml`.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh && bash tests/qmldir_test.sh`. Expected: pass.
- [ ] **Step 5: Live check** with `qs -p <repo>`, but only after asking the user to let the test stop their running shell (the auto-mode classifier blocks stopping it otherwise). If they decline, leave this to the user's hands-on test. Steps:
  - `qs -p <repo> ipc call phone toggle` shows the centred phone.
  - `toggle` again hides it.
  - The pin button docks it, and windows shrink.
  - `ipc call phone toggle` focuses the dock (`hyprctl activewindow` is unchanged, the layer has the keyboard).
  - Shift+Esc hides it, and the windows grow back.
  - `phone.json` reads `{"pinned":true,"hidden":true,…}`.
  - Unpinning brings back the centred one.
  - The log shows no QML errors.
- [ ] **Step 6: Commit** `feat(phone): centred and docked phone with home screen`

---

### Task 5: Music app

**Files:**
- Create: `components/phone/music/MusicApp.qml` (tabs, blurred cover background, player switcher), `music/NowPlaying.qml`, `music/LyricsView.qml`, `music/MiniControls.qml`, `music/Progress.qml`. Add them to `components/phone/qmldir` (with the folder prefix, e.g. `MusicApp 1.0 music/MusicApp.qml`).
- Modify: `components/phone/PhoneBody.qml` (`appComponents.music`), `components/phone/AppIcon.qml` if needed.

**Interfaces:**
- Consumes: `Media` (Task 1), `Lyrics` (Task 2), `M.progress`, `M.clock`.
- Behaviour:
  - Sets `Media.trackingPosition` and `Lyrics.wanted` true while it's on screen, false otherwise.
  - **Background**: `Media.artUrl` in an `Image`, `MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 64 }`, darkened 40 %. No art: `Theme.base`.
  - **Now playing**: cover 320 px square (rounded 16), title, `artist — album`, `Progress` (drag seeks on release, only when `Media.canSeek`), `elapsed / total` from `M.clock`, and shuffle / previous / play-pause / next / repeat. Shuffle and repeat show only when supported, previous / next only when `canGoPrevious` / `canGoNext`. `Nothing playing` when there's no player.
  - **Lyrics**: header row (48 px cover, title, `MiniControls` = ⏮ ⏯ ⏭ at 28 px). Then a `ListView` of lines: current line `Theme.text`, 20 px, DemiBold, the others `Theme.subtext` at 0.55 opacity, 16 px, wrapped. `positionViewAtIndex(current, ListView.Center)` animated over 250 ms on each change. Tapping a synced line calls `Media.seek(line.t)`. Plain lyrics are a scrollable list with no highlight. `state === "looking"` shows a quiet "…", and `"none"` shows `No lyrics`.
  - **Tabs** `Now playing` / `Lyrics` at the bottom, remembered while the shell runs.
  - **Switcher**: when `Media.players.length > 1`, a small chip at the top shows `player.identity`. Tapping it opens a list, and picking calls `Media.pickPlayer(dbusName)`.

- [ ] **Step 1: Run** `scripts/test.sh && scripts/smoke.sh` after adding the files. Expected: pass. (This task is UI only; its logic is tested in Tasks 1–2.)
- [ ] **Step 2: Live check** (same rule as Task 4 about stopping the user's shell): with fooyin playing the Sia track, `ipc call phone open music` shows the cover and a moving progress bar. The Lyrics tab highlights the line being sung, and tapping a later line jumps the song there. Pausing in fooyin updates ⏯.
- [ ] **Step 3: Commit** `feat(phone): Music app with now playing and lyrics`

---

### Task 6: Phone app (KDE Connect)

**Files:**
- Create: `services/lib/kdeconnect.js`, `services/KdeConnect.qml`, `components/phone/kdeconnect/KdeConnectApp.qml` (listed in `qmldir`)
- Modify: `components/phone/PhoneBody.qml` (`appComponents.kdeconnect`), `components/phone/HomeScreen.qml` (availability)
- Test: `tests/tst_kdeconnect.qml`

**Interfaces:**
- Produces (pure, `kdeconnect.js`):
  - `parseDevices(text: string) -> { id, name }[]`: from `kdeconnect-cli -a --id-name-only` (`"<id> <name with spaces>"` per line). Blank or junk lines are skipped.
  - `parseBattery(text: string) -> { charge: number, charging: bool } | null`: from `busctl --user get-property org.kde.kdeconnect /modules/kdeconnect/devices/<id>/battery org.kde.kdeconnect.device.battery charge isCharging`, whose output is `"i 18\nb false"`. Anything else gives `null`.
- Produces (`KdeConnect` singleton):
  - `installed` (true when `kdeconnect-cli` is on PATH; checked once).
  - `available` = `installed && devices.length > 0`, where `devices` are paired and reachable.
  - `device` (the first), `battery`.
  - `wanted`: refresh every 30 s while the app is on screen, once when the phone opens.
  - `ring()` → `["kdeconnect-cli", "-d", id, "--ring"]`.
  - `sendFiles()`: runs `["zenity", "--file-selection", "--multiple", "--separator=\n"]`, then one `["kdeconnect-cli", "-d", id, "--share", path]` per chosen path. Before zenity it calls `PhonePanel.close()` (centred) or unfocuses (docked), so zenity can take the keyboard.
  - `openSettings()` → `["kdeconnect-app"]`.
- The home screen lists `Phone` only when `KdeConnect.available`. The app shows the device name, a battery % with ⚡ while charging, `Ring`, `Send a file`, `Open KDE Connect`, and `Not reachable` if the device drops while the app is open.

- [ ] **Step 1: Write the failing tests**

```qml
function test_parseDevices() {
    compare(K.parseDevices("ad646aecbe89415e83a6d8abb1c27ec5 Galaxy A34 5G\n\n"), [{ id: "ad646aecbe89415e83a6d8abb1c27ec5", name: "Galaxy A34 5G" }]);
    compare(K.parseDevices("0 devices found\n"), []);
    compare(K.parseDevices(""), []);
}
function test_parseBattery() {
    compare(K.parseBattery("i 18\nb false\n"), { charge: 18, charging: false });
    compare(K.parseBattery("i 100\nb true"), { charge: 100, charging: true });
    compare(K.parseBattery("Failed to get property"), null);
}
```

Before writing `parseDevices`, check what `kdeconnect-cli -a --id-name-only` prints with no device. It may be empty, or a message like `0 devices found`. Make the "no devices" test match the real output.

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_kdeconnect|FAIL"`. Expected: FAIL.
- [ ] **Step 3: Implement** the library, the service and the app.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: pass.
- [ ] **Step 5: Live check:** the app shows `Galaxy A34 5G` and its battery. Tell the user before pressing `Ring`, and press it once.
- [ ] **Step 6: Commit** `feat(phone): Phone app via KDE Connect`

---

### Task 7: Bar, wallpaper picker, settings, docs

**Files:**
- Modify:
  - `components/bar/Clock.qml`: a `MouseArea`; a left click calls `PhonePanel.show("home")` when `Registry.components` has `phone`.
  - `components/bar/MediaChip.qml`: with `phone` installed, left click → `PhonePanel.show("music")` and middle click → `Media.togglePlaying()`. Without it, any click toggles play, as today. Update its header comment.
  - `components/wallpaper/PickerWindow.qml`: with `phone` installed, Shift+Enter sets `Settings.phoneWallpaper` to the middle item's local path. A remote item goes through `Wallpaper.fetch(item, path => …)` first, as `setCurrent()` does. Then it shows the toast `Phone wallpaper set`.
  - `components/wallpaper/KeysHelp.qml`: add the `Shift+Enter` row, only when `phone` is installed.
  - `services/lib/settingspages.js`: `{ id: "phone", name: "Phone", icon: 0xF011C, file: "PhonePage.qml", needs: ["phone"] }`, placed before `wallpaper`.
- Create:
  - `components/settings/PhonePage.qml`: Section `Phone`, `TextRow` `Phone wallpaper` (placeholder `Same as the desktop`, an empty commit clears it) and `SwitchRow` `Fetch lyrics online`. Add it to the settings `qmldir`.
  - `docs/components/phone.md`: what it is, opening and keys, pin / hide, apps, lyrics sources and the online setting, the SUPER+A bind line, no Queue tab, and what's coming in rounds 2–3.
- Test: `tests/tst_settingspages.qml`: `test_phonePageNeedsPhone` (shown with `["phone"]`, hidden with `["bar"]`).

- [ ] **Step 1: Write the failing test** `test_phonePageNeedsPhone`.
- [ ] **Step 2: Run** `scripts/test.sh`. Expected: FAIL.
- [ ] **Step 3: Implement** the changes above.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh && bash tests/qmldir_test.sh`. Expected: pass.
- [ ] **Step 5: Commit** `feat(phone): open from the bar, phone wallpaper, settings, docs`

---

## After the last task

Do a whole-branch review against the Review Focus list. Then:
- Install with `./install.sh --no-deps`, since the user installs every component.
- Restart the shell only if the user agrees. Never leave two instances running.
- Hand over the user's checks: SUPER+A bind, pin and hide, lyrics on a tagged song and an untagged one, and Ring.

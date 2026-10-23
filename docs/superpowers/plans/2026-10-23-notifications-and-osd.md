# Notifications + OSD Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Vesta replaces dunst (notification popups, a bell + history panel in the bar, history of 100 that survives reboots) and swayosd (volume/mic/brightness/lock-key/media popups driven by IPC keybinds).

**Architecture:** `services/Notifs.qml` owns the notification server, popups list, persisted history, do-not-disturb and the history panel's open state; pure rules live in `services/lib/notifs.js` (unit-tested). `components/notifications/` draws popups and the history panel; the bar gets a `Bell` that only shows when that component is installed. `services/Osd.qml` + `services/Brightness.qml` + `services/LockKeys.qml` back `components/osd/`, driven by an `osd` IPC target. All moving parts sit in `ModeSurface`s.

**Tech Stack:** Quickshell 0.3.2 (`Quickshell.Services.Notifications`, `Pipewire`, `Mpris`, `Hyprland`, `Io`), `brightnessctl`, `hyprctl devices -j`.

**Spec:** `docs/superpowers/specs/2026-10-23-multimode-shell-design.md` (section "Notifications & popups")

## Global Constraints
- Everything from plan 1 still holds: input never waits for animation; colours/fonts only from `Theme`; small files; comments explain why; every component folder has a complete `qmldir`; components import only `qs.core`/`qs.services`; the shell never edits `~/.config/hypr` by itself.
- **Review the staged diff before every commit.**
- History: max **100**, newest first, persisted to `$XDG_STATE_HOME/vesta/notifications.json` (default `~/.local/state/vesta/`).
- Popup: left click = default action (then dismiss), right click = dismiss, hover pauses its timeout.
- Timeout: app's `expireTimeout` (seconds) if > 0; 0 = never; unset/negative = 5 s; critical urgency = never.
- dunst owns the notification D-Bus name while it runs. Testing Task 3 needs dunst stopped for the test; ask the user first. Removing dunst/swayosd from autostart and editing `binds/system.lua` happen only in Task 7, with the user's OK.

## Review Focus
1. History file missing, empty, corrupt, or with >100 entries → shell starts, history is `[]` or trimmed to 100, nothing crashes. Test: `tst_notifs.qml::test_loadGarbage`, `test_loadTrims`.
2. Notification with no summary, no icon, HTML in body, or a very long body → card still lays out (summary falls back to app name; body elided to 4 lines). Covered by Task 3 manual `notify-send` matrix.
3. Do-not-disturb on → critical notifications still pop up (they're urgent by definition); others go only to history. Test: `tst_notifs.qml::test_dndLetsCriticalThrough`.
4. Clicking a history entry whose app is gone (after restart) → nothing happens, no error. Test: `tst_notifs.qml::test_actionAfterRestart`.
5. Volume key held down (repeat) → one OSD that stays up and updates, not a stack of popups. Covered in Task 5 by OSD being a single window whose hide timer restarts.

---

### Task 1: Notification rules (pure JS)

**Files:** Create `services/lib/notifs.js`; Test `tests/tst_notifs.qml`

**Interfaces — Produces** (`.pragma library`):
- `MAX_HISTORY = 100`
- `timeoutMs(expireTimeoutSeconds: number, critical: bool) -> number` (0 = never)
- `entryOf(n) -> {id, appName, appIcon, image, summary, body, urgency, time}` from a notification-like object (`time` = `Date.now()` passed in as 2nd arg `now`); summary falls back to appName.
- `addEntry(history, entry) -> history` (new array, newest first, trimmed to MAX_HISTORY)
- `removeEntry(history, id) -> history`
- `load(text) -> history` (garbage → `[]`; keeps only objects with numeric `id` and string `summary`; trims to MAX)
- `showPopup(dnd: bool, critical: bool) -> bool`
- `canInvoke(liveIds: number[], id) -> bool` (true only if the notification is still live)

- [ ] **Step 1: Failing tests** `tst_notifs.qml`: `test_timeoutDefault` (`timeoutMs(-1,false)==5000`), `test_timeoutApp` (`timeoutMs(3,false)==3000`), `test_timeoutNever` (`timeoutMs(0,false)==0`, `timeoutMs(3,true)==0`), `test_summaryFallback` (`entryOf({id:1,appName:"Foo",summary:""},5).summary=="Foo"`), `test_addNewestFirstAndTrim` (adding 101 entries → length 100, `[0].id==101`), `test_remove`, `test_loadGarbage` (`load("x")`, `load("")`, `load("{}")`, `load('[{"id":"a"}]')` → `[]`), `test_loadTrims` (150 valid → 100), `test_dndLetsCriticalThrough` (`showPopup(true,true)` true, `showPopup(true,false)` false, `showPopup(false,false)` true), `test_actionAfterRestart` (`canInvoke([], 7)` false, `canInvoke([7],7)` true).
- [ ] **Step 2:** `scripts/test.sh` → FAIL (module missing).
- [ ] **Step 3:** Implement `notifs.js`.
- [ ] **Step 4:** `scripts/test.sh` → PASS.
- [ ] **Step 5:** Review staged diff; commit `feat: notification rules`.

### Task 2: Notifs service

**Files:** Create `services/Notifs.qml`; Modify `core/Paths.qml` (add `stateDir` = `($XDG_STATE_HOME || ~/.local/state) + "/vesta"`)

**Interfaces — Produces** `Notifs` singleton:
- `popups: list` of live `Notification` objects to show now (newest first); `history: list` of entries (persisted); `dnd: bool` (persisted with history file as `{dnd, history}`); `unread: int`; `historyOpen: bool`.
- `invoke(id)` (default action if `canInvoke`, then dismiss), `dismiss(id)` (live notification), `dismissLatest()`, `removeFromHistory(id)`, `clearHistory()`, `toggleHistory()` (opening sets `unread = 0`), `toggleDnd()`, `popupTimeout(n) -> ms`.
- `NotificationServer { actionsSupported: true; bodyMarkupSupported: true; imageSupported: true; keepOnReload: true }`; `onNotification`: `n.tracked = true`, add entry to history, `unread++` unless panel open, add to `popups` if `showPopup(dnd, critical)`. When a notification closes (`closed` signal), remove it from `popups`.
- Persistence via `FileView` on `Paths.stateDir + "/notifications.json"` (`load()` on read; write after each change).
- IPC target `notifications` in `core/Ipc.qml`? **No** — put an `IpcHandler` inside `components/notifications/Main.qml` (Task 3) so the commands only exist when the component is installed: `dismissLatest()`, `toggleHistory()`, `toggleDnd()`, `clearHistory()`.

- [ ] **Step 1:** Implement `Notifs.qml` and `Paths.stateDir`.
- [ ] **Step 2:** `scripts/smoke.sh` exit 0.
- [ ] **Step 3:** Review; commit `feat: notifications service`.

### Task 3: Popups

**Files:** Create `components/notifications/{Main.qml, Popups.qml, Card.qml, qmldir, deps}`; Modify `core/lib/registry.js` (`ALL_COMPONENTS = ["bar", "notifications"]`); Create `docs/components/notifications.md`

**Interfaces:**
- `Card` (Item): `required property var entry` (notification or history entry: uses `appIcon`/`image`, `summary`, `body`, `appName`), shows icon (32 px, `IconImage`; falls back to app icon then nothing), summary (bold, 1 line), body (`Text.StyledText`, max 4 lines, elided), age for history (`time` → "now", "5m", "2h", date). Width 380.
- `Popups` (`PanelWindow` on `Hyprland.focusedMonitor`'s screen, top-center, `exclusionMode: ExclusionMode.Ignore`, transparent, `mask` = the column): `Column` of `ModeSurface { kind: "popup" }` each wrapping a `Card`; `MouseArea` left → `Notifs.invoke(id)`, right → `Notifs.dismiss(id)`; `Timer` per card with `Notifs.popupTimeout(n)`, paused while hovered; on expiry `n.expire()`.
- `Main.qml`: `Popups {}`, the history panel (Task 4), and the `IpcHandler` (target `notifications`).
- `deps`: `quickshell`.

- [ ] **Step 1:** Implement; `scripts/test.sh` (incl. qmldir) + `scripts/smoke.sh` pass.
- [ ] **Step 2: Manual (ask user before stopping dunst):** `pkill dunst`; run `qs -p .`; `notify-send` matrix: plain; long body; HTML `<b>bold</b>`; no icon; `-i firefox`; `-u critical` (stays); `-t 2000` (2 s); `--action=default=Open` and confirm left click prints the action (`notify-send --wait --action=default=Open hi` prints `default`); right click dismisses. Restart dunst afterwards if Task 7 isn't done.
- [ ] **Step 3:** Review; commit `feat: notification popups`.

### Task 4: History panel + bell

**Files:** Create `components/notifications/{HistoryPanel.qml, HistoryItem.qml}` (add to qmldir); Create `components/bar/Bell.qml` (add to bar qmldir); Modify `components/bar/Bar.qml` (Bell before `Indicators`); update `docs/components/{notifications,bar}.md`

**Interfaces:**
- `Bell`: visible only if `Registry.components.indexOf("notifications") !== -1`; glyph bell `0xF009A` (or `0xF009B` bell-off when `Notifs.dnd`), accent dot when `Notifs.unread > 0`; click → `Notifs.toggleHistory()`.
- `HistoryPanel`: `PanelWindow` on the focused monitor, anchored top-right under the bar (top margin 4, right margin = spacing), width 400, max height 60 % of screen, `WlrLayershell.keyboardFocus: OnDemand` while open so Esc works; content in `ModeSurface { kind: "panel"; shown: Notifs.historyOpen }`; header: "Notifications", DND toggle, "Clear all"; `ListView` of `HistoryItem` (Card + × button; click → `Notifs.invoke(id)`); empty state "No notifications". Click outside closes: a full-screen transparent `MouseArea` layer behind the panel while open (or `HyprlandFocusGrab` with `onCleared: Notifs.historyOpen = false`).

- [ ] **Step 1:** Implement; tests + smoke pass.
- [ ] **Step 2: Manual:** bell visible; dot appears after `notify-send`, clears on open; panel lists newest first; × removes; Clear all empties; DND toggle → `notify-send` shows no popup but appears in history; `-u critical` still pops; Esc and click-outside close; `qs -p . ipc call notifications toggleHistory`; restart shell → history still there; `install.sh --components bar` → no bell.
- [ ] **Step 3:** Review; commit `feat: notification history panel and bell`.

### Task 5: OSD services

**Files:** Create `services/Brightness.qml`, `services/LockKeys.qml`; Modify `services/Audio.qml` (mic: `source`, `micMuted`, `toggleMicMute()`)

**Interfaces:**
- `Brightness`: `level: real` 0–1, `available: bool`, `step(delta: real)` → runs `brightnessctl set <n>%±` then refreshes; reads current via `brightnessctl -m` (`device,class,current,percent,max`).
- `LockKeys`: `capsLock: bool`, `numLock: bool`, `refresh()` (parses `hyprctl devices -j`, main keyboard, else any keyboard with the flag).
- `Audio`: add `source: PwNode` (`Pipewire.defaultAudioSource`), `micMuted`, `toggleMicMute()`; tracker includes source.

- [ ] **Step 1:** Implement; smoke pass; probe values (brightness level matches `brightnessctl -m`, caps/num match `hyprctl devices`).
- [ ] **Step 2:** Review; commit `feat: brightness, lock keys and mic services`.

### Task 6: OSD component

**Files:** Create `components/osd/{Main.qml, Osd.qml, qmldir, deps}`; Modify `core/lib/registry.js` (`"osd"`); Create `docs/components/osd.md`

**Interfaces:**
- One `PanelWindow` on the focused monitor, bottom-center (bottom margin 80), `ExclusionMode.Ignore`, no input (`mask: Region {}`), content in `ModeSurface { kind: "popup"; shown: osd.visibleNow }`; shows icon (reuse bar's `lib/icons.js` by copying the needed functions? **No** — move `icons.js` to `services/lib/icons.js` and import it from both), label and a level bar (volume / brightness) or a state word ("Caps Lock on"), or "title — artist" for media. Hide timer 1500 ms, restarted on every show (held keys update one OSD).
- IPC target `osd` (in `Main.qml`): `volumeUp()`, `volumeDown()` (±5 %), `volumeMute()`, `micMute()`, `brightnessUp()`, `brightnessDown()` (±5 %), `capsLock()`, `numLock()` (refresh then show), `playPause()`, `next()`, `previous()`, `stop()` (Media service; show the track).
- `deps`: `quickshell`, `brightnessctl`, `pipewire`.

- [ ] **Step 1:** Implement (including the `icons.js` move; update the bar's import and `tst_baricons.qml` path).
- [ ] **Step 2:** tests + smoke pass; manual: each IPC call shows the right popup; holding volume (repeat IPC calls in a loop) keeps one popup updating.
- [ ] **Step 3:** Review; commit `feat: volume, brightness, lock-key and media popups`.

### Task 7: Hand-over (user's OK required)

- [ ] **Step 1:** Show the user the exact replacement for each `swayosd-client …` line in `~/.config/hypr/binds/system.lua` (e.g. `qs -c vesta ipc call osd volumeUp`) plus a suggested bind for `notifications dismissLatest`; edit only after a yes.
- [ ] **Step 2:** Show the autostart change (`dunst` and `swayosd-server` lines out, `qs -c vesta` in) in `~/.config/hypr/autostart/system.lua`; edit only after a yes. Run `./install.sh` so `qs -c vesta` has the current version.
- [ ] **Step 3:** Commit any repo changes (docs) after review.

## Done when
Tests and smoke pass, Task 3/4/6 manual checks hold, and with the user's OK dunst and swayosd are out of autostart with keybinds pointing at Vesta.

# Idle & Power Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An `idle` component that locks, turns screens off and sleeps on idle (per power source), answers `loginctl lock-session`, locks before every sleep, takes over the lid, runs the battery rules, and a "Stay awake" page in quick settings.

**Architecture:** Decisions are pure functions in `services/lib/idle.js` (stage times, pause rules, lid decision, battery-rule state machine), tested with qmltestrunner. A `Session` service runs the side effects (lock, lock-for-sleep, sleep, screens on/off), with its lock and sleep commands overridable by environment variables so every path can be tested without sleeping the machine. `components/idle/` holds the parts that only run when installed: idle monitors, the logind watcher + inhibitors, the lid, the battery rules, a hypridle watch.

**Tech Stack:** Quickshell 0.3.2 (`IdleMonitor` from `Quickshell.Wayland`, `Quickshell.Hyprland`, `Quickshell.Services.UPower`, `Quickshell.Io`), `systemd-inhibit`, `gdbus monitor`, `busctl`, `darwan`, `notify-send`, Hyprland 0.56 Lua (`hl.dsp.dpms`).

**Spec:** `docs/superpowers/specs/2026-10-24-idle-power-design.md`

## Global Constraints

- **Never suspend, hibernate, reboot or lock the real session to test.** Live tests run a dev instance with `VESTA_SLEEP_COMMAND` (logs instead of sleeping) and `VESTA_LOCK_COMMAND` (a Darwan test lock that unlocks itself: `env DARWAN_DATA_DIR=$HOME/Scripts/Others/darwan $HOME/Scripts/Others/darwan/target/release/darwan lock --unlock-after 8`).
- Defaults (settings.json, flat keys): `idleAcLock` 10, `idleBatteryLock` 5, `idleBatteryScreenOff` 7, `idleBatterySleep` 15 (minutes, decimals allowed, 0 = never), `idleSleepAction` "suspend", `lidAction` "suspend", `smartCaffeineFullscreen` true, `smartCaffeineMedia` false, `batteryPowerSaverBelow` 20, `batteryLow` 15, `batteryCritical` 5 (percent, 0 = never), `batteryCriticalAction` "hibernate" ("hibernate"|"suspend"|"none").
- Plugged in: only the lock step (screen-off is Darwan's own; no sleep).
- Before-sleep lock: `darwan lock --for-sleep`, wait for exit, then 500 ms, then sleep (or release the delay inhibitor).
- External monitor = any Hyprland monitor whose name doesn't start with `eDP`; with one connected a lid close does nothing.
- Caffeine pauses idle steps, never the lid. "Lid stays awake" (`Caffeine.lidStaysAwake`, not saved, starts false): lid close locks without sleeping; idle sleep skipped; critical battery still acts.
- hypridle running (checked at start and every 30 s): idle steps, lock-session answering and before-sleep lock step aside; lid + battery keep running.
- Critical battery: 60 s grace, cancelled by charging; warnings once per discharge; power saver restores the previous profile on charging unless the user changed it meanwhile.
- No edits to logind, Darwan or `~/.config/hypr` files.
- Pure logic in `.js` with tests; `qmldir` per folder; `scripts/test.sh` and `scripts/smoke.sh` pass after every task; review the staged diff before every commit; commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. Input during a pending step (mouse moved 1 s before the lock time) must cancel it — IdleMonitor resets; live check in Task 3 with a 0.2-minute lock time.
2. The battery flapping around a threshold (19 % → 21 % → 19 % while discharging) must not re-notify or re-switch — `test_batteryRulesOncePerDischarge` (Task 1).
3. Unplugging the last external monitor with the lid closed sleeps; plugging one back in before the lid closes keeps it awake — `test_lidDecision*` (Task 1), live with `VESTA_SLEEP_COMMAND` in Task 5 where possible.
4. Settings with a later step not after an earlier one (screen off 3 < lock 5) happen together, never before the lock — `test_stagesClamp` (Task 1).
5. Vesta stopping while it holds the lid / sleep inhibitors releases them (the processes die with it) — Task 4/5 live check with `systemd-inhibit --list` after stopping the dev instance.

---

### Task 1: Decision logic

**Files:**
- Create: `services/lib/idle.js`, `tests/tst_idle.qml`

**Interfaces (all pure):**
- `stages(s, onBattery)` → `{ lock, screenOff, sleep }` in **seconds**, `0` = off. `s` is the settings object (keys above). Plugged in: `{ lock: idleAcLock*60, screenOff: 0, sleep: 0 }`. On battery: lock, screen-off, sleep from the battery keys; a step that isn't after the previous enabled step is moved to it (`max`).
- `pause(c)` → `{ all: bool, sleep: bool }` from `c = { caffeine, fullscreen, smartFullscreen, playing, smartMedia, lidStaysAwake }`: `all` when caffeine, or fullscreen && smartFullscreen, or playing && smartMedia; `sleep` when `all` or lidStaysAwake.
- `lidDecision(c)` → `"none" | "lock" | "lock-sleep"` from `c = { closed, external, lidStaysAwake }`: open or external → "none"; closed && lidStaysAwake → "lock"; else "lock-sleep".
- `batteryStep(state, b, s)` → `{ state, actions }`; `b = { percent, charging, profile }`, `state = { lowDone, criticalDone, saverDone, savedProfile }` (start: all false / ""). Actions, in order, from `"saver"`, `"restore"`, `"low"`, `"critical"`, `"cancelCritical"`:
  - discharging and `percent <= batteryPowerSaverBelow` (non-zero) and not `saverDone` → `"saver"`, `saverDone`, `savedProfile = b.profile` (unless already "power-saver": then no action, `saverDone` still set, `savedProfile` "");
  - discharging, `percent <= batteryLow`, not `lowDone` → `"low"`, `lowDone`;
  - discharging, `percent <= batteryCritical`, not `criticalDone` → `"critical"`, `criticalDone`;
  - charging: if `criticalDone` → `"cancelCritical"`; if `saverDone` and `savedProfile !== ""` and `b.profile === "power-saver"` → `"restore"`; then reset all flags and `savedProfile`.

- [ ] **Step 1: Tests** in `tst_idle.qml` (with `s` = the defaults object):
  - `test_stagesOnAc` — `stages(s, false)` → `{ lock: 600, screenOff: 0, sleep: 0 }`.
  - `test_stagesOnBattery` — `{ lock: 300, screenOff: 420, sleep: 900 }`.
  - `test_stagesNever` — `idleBatterySleep: 0` → `sleep: 0`; `idleAcLock: 0` on AC → all 0.
  - `test_stagesClamp` — battery lock 5, screen-off 3, sleep 4 → `{ lock: 300, screenOff: 300, sleep: 300 }`.
  - `test_stagesDecimals` — `idleBatteryLock: 0.2` → `lock: 12`.
  - `test_pause` — caffeine → both; fullscreen+smart → both; fullscreen without smart → neither; playing+smartMedia → both; lidStaysAwake only → `{ all: false, sleep: true }`.
  - `test_lidDecisionOpen` / `test_lidDecisionExternal` / `test_lidDecisionStaysAwake` / `test_lidDecisionSleeps` — the four rows above.
  - `test_batteryRulesSequence` — discharging 21 → none; 20 (profile "performance") → `["saver"]`; 15 → `["low"]`; 5 → `["critical"]`; charging (profile "power-saver") → `["cancelCritical","restore"]` and flags reset.
  - `test_batteryRulesOncePerDischarge` — discharging 19 (profile "balanced") → `["saver"]`; 21 (still discharging) → `[]`; 19 → `[]`.
  - `test_batteryRulesUserChangedProfile` — saver at 20 from "balanced"; user switches to "performance"; charging → no `"restore"`.
  - `test_batteryRulesAlreadySaver` — at 20 with profile "power-saver" → `[]`; charging → no `"restore"`.
  - `test_batteryRulesDisabled` — `batteryLow: 0` → never `"low"`.
- [ ] **Step 2:** `scripts/test.sh` → FAIL (`idle.js unavailable`).
- [ ] **Step 3:** implement `idle.js`.
- [ ] **Step 4:** `scripts/test.sh` → pass.
- [ ] **Step 5:** Commit `feat: idle and power decision logic`.

### Task 2: Settings, Session service, component skeleton

**Files:**
- Modify: `core/Settings.qml` (the 12 keys, documented), `core/lib/registry.js` (`"idle"` after `"quicksettings"`), `services/Caffeine.qml` (`property bool lidStaysAwake: false`, `toggleLidStaysAwake()`), `README.md` and `docs/core.md` settings lists
- Create: `services/Session.qml`, `components/idle/{Main.qml,HypridleWatch.qml,qmldir,deps}`, `docs/components/idle.md`
- Test: `tests/tst_registry.qml` (`test_idleIsAComponent`)

**Interfaces:**
- `Session` singleton:
  - Commands: with `VESTA_LOCK_COMMAND` set, every lock (plain, saver, for-sleep) runs `["sh","-c", <it>]`; otherwise `["darwan","lock"]`, `["darwan","saver"]`, `["darwan","lock","--for-sleep"]`. With `VESTA_SLEEP_COMMAND` set, sleeping runs `["sh","-c", <it> + " " + action]`; otherwise `["systemctl", action]` (`action` "suspend" or "hibernate"). Both are test hooks, documented in `docs/components/idle.md`.
  - `function lock()`; `function saver()` (the idle lock step: screensaver, then Darwan locks); `function lockThen(done: var)` — runs the for-sleep lock, waits for it to exit, then 500 ms, then calls `done()`; `function sleep(action: string)` — `lockThen(() => run sleepCommand(action))`; `function screens(on: bool)` — `Hypr.dispatch('hl.dsp.dpms({ action = "on"|"off" })')`; `function resumed()` — runs `darwan resumed` (skipped when `VESTA_LOCK_COMMAND` is set) and `screens(true)`.
- `HypridleWatch`: `readonly property bool running` (`pgrep -x hypridle`, at start and every 30 000 ms); logs one warning each time it becomes true.
- `Main.qml`: a `Scope` with `HypridleWatch { id: hypridle }`; later tasks add their parts here. `deps`: `quickshell systemd upower darwan libnotify glib2`.

- [ ] **Step 1: Test** `test_idleIsAComponent` (as Task 1 of the quick settings plan).
- [ ] **Step 2:** FAIL. **Step 3:** implement. **Step 4:** tests + smoke; live: a dev instance starts with no warnings, `HypridleWatch.running` is false (temporary log line), and editing `settings.json` still applies (the Session functions are exercised from Task 3 on).
- [ ] **Step 5:** Commit `feat: idle component skeleton, session actions, settings`.

### Task 3: Idle steps

**Files:**
- Create: `components/idle/IdleSteps.qml`; Modify `Main.qml`, `qmldir`

**Interfaces:**
- Consumes `idle.js stages/pause`, `Session`, `Caffeine`, `Media.playing`, `UPower.onBattery`, `Hyprland.monitors` (fullscreen = any monitor's `activeWorkspace.hasFullscreen`), `HypridleWatch.running`.
- Three `IdleMonitor { timeout; respectInhibitors: true; enabled }` (lock, screen-off, sleep). Enabled when its stage > 0 and not `pause.all` and not `hypridle.running`; the sleep one also not `pause.sleep`. On `isIdle` true: lock → `Session.saver()`; screen-off → `Session.screens(false)`, on false → `Session.screens(true)`; sleep → `Session.sleep(Settings.idleSleepAction)`.

- [ ] **Step 1:** No new pure logic (Task 1 covers it).
- [ ] **Step 2:** tests + smoke; live with a dev instance and `VESTA_LOCK_COMMAND`/`VESTA_SLEEP_COMMAND` writing to a log file, settings temporarily `idleBatteryLock: 0.2, idleBatteryScreenOff: 0.4, idleBatterySleep: 0.6` and the machine on battery (ask the user to unplug, or verify only the AC path: `idleAcLock: 0.2`): hands off → lock at ~12 s, screens off at ~24 s, "would suspend" at ~36 s; moving the mouse at ~10 s resets it; caffeine on → nothing. Restore settings after.
- [ ] **Step 3:** Commit `feat: idle steps`.

### Task 4: lock-session and lock before sleep

**Files:**
- Create: `components/idle/Logind.qml`; Modify `Main.qml`, `qmldir`

**Interfaces:**
- One `gdbus monitor --system --dest org.freedesktop.login1` process (restarted if it exits) whose lines are matched for the session's `Lock` signal (object path from `busctl --system call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager GetSession s $XDG_SESSION_ID`) and `PrepareForSleep (true|false)`.
- `Lock` → `Session.lock()` (unless hypridle runs).
- A delay inhibitor process `systemd-inhibit --what=sleep --mode=delay --who=Vesta --why="Lock before sleep" sleep infinity`, running while the component runs and hypridle doesn't. `PrepareForSleep(true)` → `Session.lockThen(() => stop the inhibitor)`; `PrepareForSleep(false)` → start it again, `Session.resumed()`.

- [ ] **Step 1:** No pure logic to test.
- [ ] **Step 2:** tests + smoke; live: `systemd-inhibit --list` shows "Vesta … sleep … delay"; `loginctl lock-session` with `VESTA_LOCK_COMMAND` → the test lock appears and unlocks itself; stopping the dev instance → the inhibitor is gone from the list. `PrepareForSleep` itself can't be triggered without sleeping: check the handler by calling the same function from a temporary IPC call, removed before commit.
- [ ] **Step 3:** Commit `feat: answer lock-session; lock before sleep`.

### Task 5: Lid

**Files:**
- Create: `components/idle/Lid.qml`; Modify `Main.qml`, `qmldir`

**Interfaces:**
- `systemd-inhibit --what=handle-lid-switch --mode=block --who=Vesta --why="Vesta handles the lid" sleep infinity` while the component runs.
- `property bool closed` from `busctl get-property … UPower LidIsClosed` at start and a `gdbus monitor --system --dest org.freedesktop.UPower --object-path /org/freedesktop/UPower` for its PropertiesChanged.
- `readonly property bool external: Hyprland.monitors.values.some(m => !m.name.startsWith("eDP"))`.
- Re-evaluate `idle.js lidDecision` on `closed`, `external` or `lidStaysAwake` changes; act only on a change to "lock" (→ `Session.lock()`) or "lock-sleep" (→ `Session.sleep(Settings.lidAction)`), not repeatedly.

- [ ] **Step 1:** No new pure logic (Task 1).
- [ ] **Step 2:** tests + smoke; live: `systemd-inhibit --list` shows the lid block; with `VESTA_SLEEP_COMMAND`, ask the user to close and open the lid once → log shows lock + "would suspend"; with "Lid stays awake" on → lock only. Stopping the instance removes the block.
- [ ] **Step 3:** Commit `feat: vesta handles the lid`.

### Task 6: Battery rules

**Files:**
- Create: `components/idle/BatteryRules.qml`; Modify `Main.qml`, `qmldir`

**Interfaces:**
- On every `Battery.percent` / `Battery.charging` change (only when `Battery.present`): `idle.js batteryStep`; actions: `"saver"` → `PowerProfiles` to power saver (through `PowerProfile`, add `function set(profile: string)`); `"restore"` → `PowerProfile.set(savedProfile)`; `"low"` → `notify-send -a Vesta "Battery low" "<n> % left"`; `"critical"` → `notify-send -u critical -a Vesta "Battery critical" "<action> in 60 s unless you plug in"` and a 60 s Timer → `Session.sleep(...)` for hibernate/suspend (nothing for "none"); `"cancelCritical"` → stop the Timer.

- [ ] **Step 1:** No new pure logic (Task 1).
- [ ] **Step 2:** tests + smoke; live: a temporary override of `Battery.percent`/`charging` through a test-only IPC call (removed before commit) drives 21 → 20 → 15 → 5 → charging with `VESTA_SLEEP_COMMAND`: profile switches and comes back, two notifications, the critical one, "would hibernate" after 60 s — and plugging (charging) within the grace stops it.
- [ ] **Step 3:** Commit `feat: battery rules`.

### Task 7: Stay awake page in quick settings

**Files:**
- Create: `components/quicksettings/{StayAwakePage.qml,SwitchRow.qml}`; Modify `Tiles.qml` (Caffeine tile: `hasMore` when `"idle"` is installed → `QuickSettings.show("awake")`; subtitle "Lid stays awake" and `on` when `Caffeine.lidStaysAwake`), `Panel.qml` (page `"awake"`), `qmldir`, `docs/components/quicksettings.md`, `docs/components/idle.md`

**Interfaces:**
- `SwitchRow.qml`: `property string title; property string detail; property bool on; signal toggled`.
- `StayAwakePage.qml` (a `ListPage`, title "Stay awake"): rows Caffeine (`Caffeine.toggle`), Lid stays awake (`Caffeine.toggleLidStaysAwake`, detail "Closing the lid locks but doesn't sleep"), Stay awake while fullscreen (`Settings.smartCaffeineFullscreen`), Stay awake while media plays (`Settings.smartCaffeineMedia`). The last three only when `"idle"` is installed.

- [ ] **Step 1:** No pure logic.
- [ ] **Step 2:** tests + smoke; live: › on Caffeine opens the page, each switch flips its value (`settings.json` for the two smart ones), the tile subtitle shows "Lid stays awake"; bar-only and quicksettings-without-idle installs: no ›.
- [ ] **Step 3:** Commit `feat: stay awake page in quick settings`.

### Task 8: Install (no config edits; the user OK'd building and installing this step)

- [ ] **Step 1:** `./install.sh --no-deps` (all deps present: check `pacman -Q systemd upower libnotify glib2 darwan`), restart `qs -c vesta -d`; `systemd-inhibit --list` shows Vesta's sleep delay and lid block; `loginctl lock-session` is **not** run for real (it would lock the user's session) — tell the user SUPER+L now locks with Darwan and let them try it.

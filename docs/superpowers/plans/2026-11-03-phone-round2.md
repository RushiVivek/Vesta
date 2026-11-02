# Phone, Round 2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Four new phone apps, **Clock** (alarms, timer, stopwatch, pomodoro), **Calendar** (month + agenda, local `.ics` events with reminders), **Weather** (Open-Meteo, city from Settings) and **Notes** (Markdown files), plus the weather glance on the home screen.

**Architecture:** Same split as round 1. Pure logic in `services/lib/clock.js`, `ics.js`, `weather.js`, `notes.js` (unit-tested); live state in four services, `Alarms`, `Calendar`, `Weather`, `Notes`, which keep running while the phone is closed only where the spec allows (alarms/timers and calendar reminders keep their own timers; nothing polls). Each app is a folder under `components/phone/` that reads its service. An app's inner screen (a note being edited, the event form) is a `sub` view in `PhonePanel`, so Esc and the back button step out of it before going home, and pinning (which swaps windows) loses nothing.

**Tech Stack:** Quickshell 0.3.2 (QML, `Process`, `FileView`, `SystemClock`), Qt `qmltestrunner`, `curl`, `notify-send` (libnotify), `pw-play` (pipewire-audio), `inotifywait` (inotify-tools), `gio`, freedesktop sounds.

**Spec:** `docs/superpowers/specs/2026-11-02-phone-design.md` (round 2 = "Clock, Calendar, Weather, Notes"). Round 1 plan for reference: `docs/superpowers/plans/2026-11-02-phone-round1.md`.

## Global Constraints

- App ids (added to `APPS` in `services/lib/phone.js`, so `qs -c vesta ipc call phone open clock` etc. work): `"clock"`, `"calendar"`, `"weather"`, `"notes"`. Home-screen order: Music, Clock, Calendar, Weather, Notes, Phone.
- Copy: app names `Clock`, `Calendar`, `Weather`, `Notes`. Clock tabs `Alarms` / `Timer` / `Stopwatch` / `Pomodoro`. Ring actions `Stop` / `Snooze`. Weather empty state `Set your city` with button `Open settings`. Notes empty state `No notes yet`; an empty note's title `New note`. Calendar empty day `Nothing on this day`.
- Ringing: a looping sound plus a critical notification, until Stop / Snooze (in the notification or the Clock app). Sound `/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga`, played with `["pw-play", path]`, restarted on exit while anything rings. Notification `["notify-send", "-a", "Vesta", "-u", "critical", "-p", "-w", "-A", "stop=Stop", "-A", "snooze=Snooze", title, body]` (timers: no `snooze` action); it prints the notification id, then the chosen action; no action line (dismissed without a choice) = Stop. Stopped from the Clock app instead: close it with `["gdbus", "call", "--session", "--dest", "org.freedesktop.Notifications", "--object-path", "/org/freedesktop/Notifications", "--method", "org.freedesktop.Notifications.CloseNotification", id]`, which also ends that `notify-send`. Snooze = 5 minutes. **Unanswered for 60 s:** an alarm snoozes itself; a timer stops its sound and leaves a plain `Timer done` notification. **Snooze limit** (user decided): `Settings.alarmSnoozeLimit`, default 3, `0` = forever; manual and automatic snoozes both count. At the limit the `Snooze` action is left out, and an unanswered ring stops and sends `Missed alarm`.
- Alarms and timers never ring more than 60 s late. One missed during suspend or while the shell was down doesn't ring; it sends a plain notification instead (user decided): `["notify-send", "-a", "Vesta", "Missed alarm", "<time> · <label>"]` (timers: `Timer done` / `Ended at <time>`). Shell-down misses are found from `seenAt` in `alarms.json`, saved at each check while any alarm is on (spec non-goal: no waking from suspend). Everything is computed from wall-clock timestamps (`Date.now()`), never by counting timer ticks.
- Pomodoro defaults: work 25 min, short break 5, long break 15, long break after every 4th work block. At each switch: `["notify-send", "-a", "Vesta", title, body]` and one `["pw-play", "/usr/share/sounds/freedesktop/stereo/complete.oga"]`.
- Alarms state `~/.local/state/vesta/alarms.json`: `{ "alarms": [{ id, hour, minute, label, days: int[] /* 0 = Sun … 6 = Sat, [] = once */, on, snoozeUntil /* ms, 0 = none */, snoozes /* this ring's count */ }], "seenAt": ms, "pomodoro": { work, short, long, every } }`. Junk = no alarms, default pomodoro. Timer and stopwatch live only while the shell runs.
- Calendar folder `~/.local/share/vesta/calendar/` (created on start), one event per `<uid>.ics`, `uid` = 16 random hex chars + `@vesta`. Files end lines with CRLF and fold at 75 octets. All-day = `DTSTART;VALUE=DATE:` with an exclusive `DTEND`. Timed events are written as local floating times (`DTSTART:20261103T090000`); read: `…Z` = UTC, `TZID=…` and floating = local (no timezone database in QML; docs say so). Reminder = one `VALARM` with `ACTION:DISPLAY` and `TRIGGER:-PT<n>M`. `RRULE` events show on their first date only.
- Reminder choices (minutes before): none, 0, 5, 15, 30, 60, 1440. Reminder notification: `["notify-send", "-a", "Vesta", "-i", "x-office-calendar", summary, "<time> · <in N min | now>"]`.
- Folder watch: `["inotifywait", "-m", "-q", "-e", "close_write,moved_to,moved_from,delete,create", dir]` for the calendar folder only; any output re-lists after 300 ms of quiet.
- Open-Meteo: forecast `https://api.open-meteo.com/v1/forecast?latitude=<lat>&longitude=<lon>&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m&hourly=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=auto&forecast_days=7` plus `&temperature_unit=fahrenheit&wind_speed_unit=mph` when units are `"f"`. Geocoding `https://geocoding-api.open-meteo.com/v1/search?name=<encoded>&count=6&language=en&format=json`. Fetched with `["curl", "-fsS", "--proto", "=https", "--max-time", "10", "-A", "Vesta shell", "--url", url]`. Cache `~/.cache/vesta/weather.json` `{ fetchedAt, lat, lon, units, data }`; stale after 30 min or when place/units change. Only fetched while something shows weather (`wantedBy > 0`); no IP lookup.
- Settings keys (in `core/Settings.qml`, alias + adapter pattern like `lyricsOnline`): `alarmSnoozeLimit` (int, default 3, 0 = forever; Settings → Phone row `Snoozes before giving up` with choices 1 / 3 / 5 / `Forever`, added in Task 2), `weatherPlace` (string, `""` = not set), `weatherLat` (real, 0), `weatherLon` (real, 0), `weatherUnits` (`"c"` | `"f"`, default `"c"`), `notesFolder` (string, `""` = `~/.local/share/vesta/notes`).
- Notes: `*.md` files directly in the folder (no subfolders), sorted newest-modified first. New file name `YYYY-MM-DD HH-MM-SS.md` (local time), `-2`, `-3`… on a clash. Autosave 600 ms after the last keystroke, and at once on leaving the note. A note left empty is removed; deleting a note uses `["gio", "trash", "--", path]` (never a hard delete), after a confirm.
- Every command is an argv list. Never a shell string with a path, a title, a city or note text spliced into it (`sh -c` with `"$1"` arguments is fine, as `WallpaperFolder` does).
- Phone keys: the app's text fields take typing; Esc and the back button first leave the app's sub view (`PhonePanel.sub`), then go home, then hand back / close as in round 1.
- `components/phone/deps` gains `libnotify pipewire-audio sound-theme-freedesktop inotify-tools`.
- Live tests: as round 1 (lock check before injected keys, focused throwaway target only, never two `qs -c vesta` instances). Ring tests use a 1-minute timer, never an alarm on the user's real alarms; delete test events/notes afterwards.
- Repo conventions: small files with a header comment, `qmldir` in every component folder (app subfolders listed with their prefix), components import only `qs.core` / `qs.services`, `scripts/test.sh` and `scripts/smoke.sh` pass after every task.

## Review Focus

1. **Suspend or a shell restart across an alarm time:** an alarm whose time passed while asleep doesn't ring on wake but gives one `Missed alarm` notification; one due in the last minute still rings once (not twice, not every tick). A once-only alarm turns itself off after ringing or being missed. → `test_check` (Task 2).
2. **Calendar files written by other tools:** folded lines, escaped `\,` `\;` `\n`, UTC `Z` times, `TZID=` times, `DURATION` instead of `DTEND`, an all-day event spanning several days, and a file with no `VEVENT`. Editing such an event keeps every line Vesta doesn't own (attendees, `RRULE`, `X-` properties). → `test_parseOdd`, `test_updateKeeps` (Task 4).
3. **Notes edited outside while open in the phone:** an outside change reloads the editor when nothing is unsaved; autosave never writes the editor's older text over it. Typing then switching notes saves to the note that was typed in, not the new one. → `test_saveTarget` (Task 8) plus the service's watch.
4. **Weather response quirks:** `current.time` at a half hour, a missing field, fewer than 12 hourly entries left, and an error body (`{"error":true,"reason":"…"}`): parsing gives `null` or fills what it can, never NaN on screen. A city name with spaces, commas and non-ASCII (`São Paulo`) is encoded. → `test_parseForecast`, `test_urls` (Task 6).
5. **Ring dismissed by swiping the notification away or by the Clock app:** the sound stops, the other one's notification closes (no orphan `notify-send -w` left waiting), and two things ringing at once each stop on their own. → `test_parseRing` (Task 2) plus the live ring check (Task 3).

---

### Task 1: Phone plumbing: sub views, new app ids, shared widgets

**Files:**
- Modify: `services/lib/phone.js` (`APPS`, `sub`), `services/PhonePanel.qml`, `components/phone/PhoneBody.qml` (Esc / back go through `PhonePanel.back()`; unchanged), `components/phone/music/MusicApp.qml` (use `Tabs`), `components/phone/qmldir`
- Create: `components/phone/common/Tabs.qml` (the pill tab row from MusicApp, generalised), `common/Field.qml` (single-line text input with placeholder, Theme colours, `signal accepted`), `common/PillButton.qml` (rounded text/glyph button, `primary` and `danger` looks); listed in `components/phone/qmldir` as `Tabs 1.0 common/Tabs.qml` etc.
- Test: `tests/tst_phone.qml`

**Interfaces:**
- Produces (pure, `phone.js`): state gains `sub: string` (`""` = the app's main screen). `esc(s)`: `sub !== ""` → `{ sub: "" }`; else as before. `goTo`, `open`, `toggle` and `close` reset `sub` to `""`. `parseState` ignores `sub` (not persisted).
- Produces (`PhonePanel`): `sub` property, `enter(sub: string)` (sets it, keeps app), `back()` unchanged name, now stepping out of `sub` first. `clockTab: string` (`"alarms"` default), kept while the shell runs, like `musicTab`.
- Produces (widgets): `Tabs { model: [{ id, name }]; current: string; signal picked(string id) }`; `Field { text; placeholder; signal accepted(string text); function focusIn() }`; `PillButton { text; glyph; primary: bool; danger: bool; signal clicked }`.

- [ ] **Step 1: Write the failing tests** in `tst_phone.qml`

```qml
function test_newApps() {
    for (const a of ["clock", "calendar", "weather", "notes"])
        compare(P.appOf(a), a);
}
function test_subBack() {
    const s = { centre: true, pinned: false, hidden: false, focused: false, app: "notes", sub: "edit" };
    const a = P.esc(s);
    compare(a.app, "notes"); compare(a.sub, ""); compare(a.centre, true);
    compare(P.esc(a).app, "home");
    compare(P.open(s, "clock").sub, "");
    compare(P.close(s).sub, "");
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_phone|FAIL"`. Expected: FAIL on both.
- [ ] **Step 3: Implement** the `phone.js` / `PhonePanel` changes and the three widgets; switch MusicApp's tab row to `Tabs` (same look, same `PhonePanel.musicTab` binding).
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`. Open the phone, Music still switches tabs by click and Tab key.
- [ ] **Step 5: Commit** `feat(phone): sub views for apps, new app ids, shared widgets`

---

### Task 2: Alarms service: alarms, timer, stopwatch, pomodoro, ringing

**Files:**
- Create: `services/lib/clock.js` (`.pragma library`), `services/Alarms.qml`
- Modify: `core/Settings.qml` (`alarmSnoozeLimit`), `components/settings/PhonePage.qml` (a `Clock` section with that row)
- Test: `tests/tst_clock.qml`

**Interfaces:**
- Produces (pure, `clock.js`):
  - `parseAlarms(text) -> { alarms: Alarm[], pomodoro: { work, short, long, every } }`: drops entries with a bad hour (0–23) / minute (0–59); missing `days` = `[]`, `on` = `true`, `label` = `""`, `snoozeUntil` = 0, `snoozes` = 0; `seenAt` missing = 0 (nothing counts as missed); junk = `{ alarms: [], pomodoro: DEFAULT_POMODORO, seenAt: 0 }`.
  - `DEFAULT_POMODORO = { work: 25, short: 5, long: 15, every: 4 }`.
  - `nextFire(alarm, afterMs) -> number`: the first time (ms, seconds = 0) strictly after `afterMs` the alarm is set for, on one of its `days` (`[]` = any day); `-1` when off. A pending `snoozeUntil > afterMs` wins if earlier.
  - `check(alarm, fromMs, toMs) -> { at: number, missed: bool } | null`: `t = nextFire(alarm, fromMs)`; `null` when `t < 0 || t > toMs`; else `missed = toMs - t > 60000`. `fromMs <= 0` = `null` (first run).
  - `afterRing(alarm) -> Alarm`: clears `snoozeUntil` and `snoozes`; a once-only alarm (`days: []`) becomes `on: false`. Used for Stop, missed, and giving up at the limit.
  - `snoozed(alarm, nowMs) -> Alarm`: `snoozeUntil = nowMs + 300000`, `snoozes + 1`.
  - `canSnooze(alarm, limit) -> bool`: `limit === 0 || alarm.snoozes < limit`.
  - `daysLabel(days) -> string`: `[]` → `"Once"`, all 7 → `"Every day"`, `[1..5]` → `"Weekdays"`, `[0,6]` → `"Weekends"`, else short names in Mon-first order (`"Mon, Wed"`).
  - `pomodoroNext(phase, done, p) -> { phase: "work"|"short"|"long", done, minutes }`: after `"work"`, `done + 1`; a long break when `(done + 1) % p.every === 0`; after a break, `"work"`.
  - `stopwatch(ms) -> string`: `"m:ss.cc"`, `"h:mm:ss.cc"` from an hour.
  - `parseRing(stdout) -> { id: number /* -1 unknown */, action: "stop" | "snooze" }`: first line the id, a later line `snooze` = snooze, anything else = stop.
  - Countdown text reuses `media.js` `clock(seconds)`.
- Produces (`Alarms` singleton):
  - `alarms`, `add(hour, minute, label, days)`, `update(id, change)`, `remove(id)`; saved to `alarms.json` on every change (FileView `setText`, read before first save).
  - Check loop: one `Timer`, interval `clamp(nextAny − now, 1000, 60000)`, re-armed on change; on trigger (and once at start from the saved `seenAt`), for each alarm `check(a, seenAt, now)`: rings it, or sends `Missed alarm` and applies `afterRing` when `missed`; then `seenAt = now` (saved). A running timer whose end passed more than 60 s ago sends `Timer done` instead of ringing.
  - Timer: `timerTotal`, `timerEnd` (ms, 0 = not running), `timerLeft` (ms while paused), `startTimer(ms)`, `pauseTimer()`, `resumeTimer()`, `resetTimer()`, `timerRemaining` (ms, updated by a 250 ms `Timer` only while the Clock app shows it (`ticking`) or the timer runs).
  - Stopwatch: `swStart`, `swAccum`, `laps: number[]`, `swElapsed()`, `startStopwatch()`, `pauseStopwatch()`, `lap()`, `resetStopwatch()`.
  - Pomodoro: `pomodoro` (settings object), `pomoPhase`, `pomoDone`, `pomoEnd`, `startPomodoro()`, `skipPomodoro()`, `stopPomodoro()`, `setPomodoro(change)` (saved).
  - Ringing: `ringing: [{ key, kind: "alarm"|"timer", label }]`, `stop(key)` (`afterRing`), `snooze(key)` (alarms only, `snoozed`, only while `canSnooze`), and a 60 s timeout per ring: alarm → `snooze` if `canSnooze`, else stop + `Missed alarm`; timer → stop + `Timer done`. A ring's notification offers `Snooze` only while `canSnooze`. One `notify-send -p -w` process per ring, created from an inline `Component`, its id read as soon as it prints; Stop/Snooze from the Clock app closes that notification by id (Global Constraints). The sound loop runs while `ringing.length > 0`.

- [ ] **Step 1: Write the failing tests**

```qml
function at(h, m, d) { return new Date(2026, 10, d ?? 3, h, m).getTime(); } // 3 Nov 2026 is a Tuesday
function test_nextFire() {
    const a = { id: "a", hour: 7, minute: 30, days: [], on: true, label: "", snoozeUntil: 0 };
    compare(C.nextFire(a, at(6, 0)), at(7, 30));
    compare(C.nextFire(a, at(7, 30)), at(7, 30, 4));
    compare(C.nextFire(Object.assign({}, a, { days: [6] }), at(8, 0)), at(7, 30, 7));
    compare(C.nextFire(Object.assign({}, a, { on: false }), at(6, 0)), -1);
    compare(C.nextFire(Object.assign({}, a, { snoozeUntil: at(6, 5) }), at(6, 0)), at(6, 5));
}
function test_check() {
    const a = { id: "a", hour: 7, minute: 30, days: [], on: true, label: "", snoozeUntil: 0, snoozes: 0 };
    compare(C.check(a, at(7, 29), at(7, 30) + 400), { at: at(7, 30), missed: false });
    compare(C.check(a, at(7, 30) + 400, at(7, 30) + 1400), null);   // not twice
    compare(C.check(a, at(1, 0), at(9, 0)), { at: at(7, 30), missed: true });   // slept through it
    compare(C.check(a, at(7, 29), at(7, 30) + 59000).missed, false);
    compare(C.check(a, 0, at(9, 0)), null);
    compare(C.afterRing(a).on, false);
    compare(C.afterRing(Object.assign({}, a, { days: [1], snoozes: 2 })).snoozes, 0);
    compare(C.afterRing(Object.assign({}, a, { days: [1] })).on, true);
}
function test_snooze() {
    const a = { id: "a", hour: 7, minute: 30, days: [1], on: true, label: "", snoozeUntil: 0, snoozes: 2 };
    const s = C.snoozed(a, at(7, 31));
    compare(s.snoozeUntil, at(7, 36)); compare(s.snoozes, 3);
    compare(C.canSnooze(a, 3), true);
    compare(C.canSnooze(s, 3), false);
    compare(C.canSnooze(s, 0), true);   // 0 = forever
}
function test_parseAlarms() {
    compare(C.parseAlarms("junk").alarms, []);
    compare(C.parseAlarms("junk").pomodoro, { work: 25, short: 5, long: 15, every: 4 });
    const r = C.parseAlarms(JSON.stringify({ alarms: [{ id: "x", hour: 25, minute: 0 }, { id: "y", hour: 6, minute: 5 }] }));
    compare(r.alarms.length, 1);
    compare(r.alarms[0].days, []); compare(r.alarms[0].on, true);
}
function test_labels() {
    compare(C.daysLabel([]), "Once");
    compare(C.daysLabel([0, 1, 2, 3, 4, 5, 6]), "Every day");
    compare(C.daysLabel([1, 2, 3, 4, 5]), "Weekdays");
    compare(C.daysLabel([6, 0]), "Weekends");
    compare(C.daysLabel([3, 1]), "Mon, Wed");
    compare(C.stopwatch(61234), "1:01.23");
    compare(C.stopwatch(3600000), "1:00:00.00");
}
function test_pomodoro() {
    const p = C.DEFAULT_POMODORO;
    compare(C.pomodoroNext("work", 0, p), { phase: "short", done: 1, minutes: 5 });
    compare(C.pomodoroNext("work", 3, p), { phase: "long", done: 4, minutes: 15 });
    compare(C.pomodoroNext("short", 1, p), { phase: "work", done: 1, minutes: 25 });
}
function test_parseRing() {
    compare(C.parseRing("42\nsnooze\n"), { id: 42, action: "snooze" });
    compare(C.parseRing("42\nstop\n"), { id: 42, action: "stop" });
    compare(C.parseRing("42\n"), { id: 42, action: "stop" });
    compare(C.parseRing(""), { id: -1, action: "stop" });
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_clock|FAIL"`. Expected: FAIL, `clock.js` not found.
- [ ] **Step 3: Implement `clock.js`, then `Alarms.qml`** (register in `services/qmldir` if the folder lists singletons explicitly).
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`. (Ringing is checked live in Task 3.)
- [ ] **Step 5: Commit** `feat(alarms): alarms, timer, stopwatch and pomodoro that ring with the phone closed`

---

### Task 3: Clock app

**Files:**
- Create: `components/phone/clock/ClockApp.qml` (Tabs + one page per tab + a ringing banner on top while `Alarms.ringing` is non-empty, with `Stop` / `Snooze`), `clock/AlarmsPage.qml` (list: big time, label, `daysLabel`, on/off toggle; `+` opens the alarm form as sub view `"alarm:<id|new>"`), `clock/AlarmForm.qml` (hour/minute steppers honouring `Settings.clock24h`, label `Field`, seven day chips Mon-first, Delete for existing), `clock/TimerPage.qml` (ring of progress, remaining `m:ss`, presets 1 / 5 / 10 / 15 min, custom minutes `Field`, start/pause/reset), `clock/StopwatchPage.qml` (time, start/pause, lap, reset, laps list newest first), `clock/PomodoroPage.qml` (phase name, remaining, blocks done, start/skip/stop, the three lengths and `every` editable as steppers)
- Modify: `components/phone/PhoneBody.qml` (`{ id: "clock", name: "Clock", glyph: <mdi clock-outline>, tint: "#5b8def", screen: clockApp, ready: true, listed: true }`), `components/phone/qmldir`, `components/phone/deps`

**Interfaces:**
- Consumes: `Alarms` (Task 2), `PhonePanel.clockTab`, `PhonePanel.sub` / `enter()` (Task 1), `Tabs`, `Field`, `PillButton`.
- Produces: `ClockApp.handleKey(event) -> bool`: Space = start/pause on Timer, Stopwatch and Pomodoro; L = lap; Tab cycles tabs. Sets `Alarms.ticking` while shown.

- [ ] **Step 1: Build the app** from the files above; times use `Theme.fontFamily` with tabular figures (`font.features: { "tnum": 1 }`).
- [ ] **Step 2: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`.
- [ ] **Step 3: Install and check live** (`./install.sh --no-deps` (all components: `--components X` installs only X), restart the one `qs -c vesta`): `qs -c vesta ipc call phone open clock` shows the Clock; start a 1-minute timer, close the phone; after a minute the sound loops and a critical notification shows `Stop`. Click `Stop` in the notification: sound ends. Start another, let it ring, press `Stop` in the Clock app: sound ends and the notification goes. Add an alarm 2 minutes ahead and leave it: after 60 s it stops and rings again 5 minutes later; `Snooze` it from the notification once; with the limit set to 1 in Settings, the next unanswered ring ends with `Missed alarm`. Delete it.
- [ ] **Step 4: Commit** `feat(phone): Clock app`

---

### Task 4: Calendar service: .ics files, folder watch, reminders

**Files:**
- Create: `services/lib/ics.js` (`.pragma library`), `services/Calendar.qml`
- Test: `tests/tst_ics.qml`

**Interfaces:**
- Produces (pure, `ics.js`). `Event = { uid, summary, start: Date, end: Date, allDay: bool, reminder: number /* minutes before, -1 none */, recurring: bool, path: string }`:
  - `parse(text) -> Event | null` (path left `""`): unfolds lines, unescapes text, reads the first `VEVENT`; `end` from `DTEND`, else `DTSTART + DURATION`, else start (+1 day when all-day); the first `VALARM`'s relative `TRIGGER` (`-PT15M`, `-P1D`, `PT0S`) as minutes. No `VEVENT` or no `DTSTART` = `null`.
  - `serialize(ev, nowMs) -> string`: a whole `VCALENDAR` (`PRODID:-//Vesta//Phone//EN`, `VERSION:2.0`, `UID`, `DTSTAMP` in UTC, `SUMMARY`, `DTSTART`, `DTEND`, optional `VALARM`), CRLF, folded, escaped.
  - `update(raw, ev, nowMs) -> string`: `raw` with the first `VEVENT`'s `SUMMARY`, `DTSTART`, `DTEND`, `DURATION`, `DTSTAMP` and `VALARM` blocks replaced by `ev`'s; every other line untouched.
  - `onDay(events, day: Date) -> Event[]`: events that cover any part of that local day (all-day `end` exclusive), all-day first, then by start.
  - `monthGrid(year, month, firstDow) -> Date[]`: 42 days from the `firstDow` on or before the 1st.
  - `reminderAt(ev) -> number`: `start − reminder min` in ms, `-1` without one.
  - `newUid() -> string`.
  - `splitListing(out) -> { path, text }[]`: records from `printf '%s\0' path; cat; printf '\0'` output.
- Produces (`Calendar` singleton):
  - `dir` (`~/.local/share/vesta/calendar`, `mkdir -p` on start), `events: Event[]` (each with its `path`), `raws: { path: text }`.
  - Listing: `["sh", "-c", 'for f in "$1"/*.ics; do [ -f "$f" ] || continue; printf "%s\\0" "$f"; cat -- "$f"; printf "\\0"; done', "sh", dir]`, parsed with `splitListing` + `parse`; files that don't parse are skipped.
  - Watch: the `inotifywait` process from Global Constraints, restarted if it exits; output → re-list after 300 ms.
  - `save(ev)`: new → `<dir>/<uid>.ics` with `serialize`; existing → `update(raws[ev.path], …)` to the same path. Written through one `FileView` (`atomicWrites`), one write at a time (queue).
  - `remove(ev)`: `["rm", "--", ev.path]` (the app confirms first).
  - Reminders: one `Timer` aimed at the earliest `reminderAt` after `lastCheck`; fires each reminder with `lastCheck < at <= now && now − at <= 60000` (same "never late" rule as alarms).
  - `selected: Date` (today on start), `draft: Event | null` (the form's event; kept here so pinning keeps it).

- [ ] **Step 1: Write the failing tests**

```qml
const CRLF = "\r\n";
function cal(lines) { return ["BEGIN:VCALENDAR", "VERSION:2.0", "BEGIN:VEVENT"].concat(lines, ["END:VEVENT", "END:VCALENDAR"]).join(CRLF); }
function test_parseBasic() {
    const e = I.parse(cal(["UID:a@x", "SUMMARY:Dentist", "DTSTART:20261103T090000", "DTEND:20261103T100000",
                           "BEGIN:VALARM", "ACTION:DISPLAY", "TRIGGER:-PT15M", "END:VALARM"]));
    compare(e.summary, "Dentist");
    compare(e.start.getTime(), new Date(2026, 10, 3, 9, 0).getTime());
    compare(e.allDay, false); compare(e.reminder, 15);
}
function test_parseOdd() {
    const e = I.parse(cal(["UID:b", "SUMMARY:Long title that is fold", " ed\\, with\\; escapes\\nnext", "DTSTART:20261103T033000Z", "DURATION:PT1H30M", "RRULE:FREQ=WEEKLY"]));
    compare(e.summary, "Long title that is folded, with; escapes\nnext");
    compare(e.start.getTime(), Date.UTC(2026, 10, 3, 3, 30));
    compare(e.end.getTime() - e.start.getTime(), 90 * 60000);
    compare(e.recurring, true);
    const t = I.parse(cal(["UID:c", "DTSTART;TZID=Asia/Kolkata:20261104T180000"]));
    compare(t.start.getTime(), new Date(2026, 10, 4, 18, 0).getTime());
    const d = I.parse(cal(["UID:d", "DTSTART;VALUE=DATE:20261103", "DTEND;VALUE=DATE:20261106"]));
    compare(d.allDay, true);
    compare(I.onDay([d], new Date(2026, 10, 5)).length, 1);
    compare(I.onDay([d], new Date(2026, 10, 6)).length, 0);
    compare(I.parse("BEGIN:VCALENDAR\r\nEND:VCALENDAR"), null);
}
function test_roundTrip() {
    const ev = { uid: "u@vesta", summary: "A, b; c", start: new Date(2026, 10, 3), end: new Date(2026, 10, 4), allDay: true, reminder: 1440, recurring: false, path: "" };
    const text = I.serialize(ev, Date.UTC(2026, 10, 1));
    verify(text.indexOf("DTSTART;VALUE=DATE:20261103\r\n") !== -1);
    verify(text.split("\r\n").every(l => l.length <= 75));
    const back = I.parse(text);
    compare(back.summary, "A, b; c"); compare(back.reminder, 1440); compare(back.allDay, true);
}
function test_updateKeeps() {
    const raw = cal(["UID:z", "SUMMARY:Old", "DTSTART:20261103T090000", "DTEND:20261103T100000", "ATTENDEE:mailto:x@y", "RRULE:FREQ=DAILY", "X-FOO:bar"]);
    const ev = I.parse(raw); ev.summary = "New";
    const out = I.update(raw, ev, 0);
    for (const keep of ["ATTENDEE:mailto:x@y", "RRULE:FREQ=DAILY", "X-FOO:bar", "UID:z"])
        verify(out.indexOf(keep) !== -1, keep);
    compare(I.parse(out).summary, "New");
}
function test_grid() {
    const g = I.monthGrid(2026, 10, 1);   // November 2026, Monday first
    compare(g.length, 42);
    compare(g[0].getTime(), new Date(2026, 9, 26).getTime());
    compare(I.reminderAt({ start: new Date(2026, 10, 3, 9, 0), reminder: 15 }), new Date(2026, 10, 3, 8, 45).getTime());
    compare(I.reminderAt({ start: new Date(), reminder: -1 }), -1);
}
function test_splitListing() {
    compare(I.splitListing("/a.ics\0X\0/b.ics\0Y\0"), [{ path: "/a.ics", text: "X" }, { path: "/b.ics", text: "Y" }]);
    compare(I.splitListing(""), []);
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_ics|FAIL"`. Expected: FAIL, `ics.js` not found.
- [ ] **Step 3: Implement `ics.js`, then `Calendar.qml`.**
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`.
- [ ] **Step 5: Commit** `feat(calendar): local .ics events with a folder watch and reminders`

---

### Task 5: Calendar app

**Files:**
- Create: `components/phone/calendar/CalendarApp.qml` (month header with ‹ › and the month name, tap the name for today; weekday initials from `Qt.locale()`; the 6×7 grid with today ringed, the selected day filled, a dot under days with events; below, the selected day's agenda from `onDay`, `Nothing on this day` when empty; `+` button), `calendar/EventForm.qml` (sub view `"event"`, edits `Calendar.draft`: title `Field`, date with ‹ › day steppers, `All day` toggle, start/end times as `HH:MM` fields honouring `Settings.clock24h`, reminder chips from Global Constraints, Save / Delete (with a confirm) / Cancel; recurring events show a line `Repeats — shown on its first date only`)
- Modify: `components/phone/PhoneBody.qml` (`calendar` entry, tint `"#e8a33d"`), `components/phone/qmldir`

**Interfaces:**
- Consumes: `Calendar` (Task 4), `PhonePanel.enter("event")`, widgets (Task 1).
- Produces: `CalendarApp.handleKey(event) -> bool`: ←/→ day, ↑/↓ week, PageUp/PageDown month, `T` today, `N` new event, Enter edits the first event of the day. Inside the form, keys go to the fields.

- [ ] **Step 1: Build the app.** First day of week = `Qt.locale().firstDayOfWeek`. Saving with an empty title uses `(No title)`; end before start is refused (end field turns `Theme.urgent`).
- [ ] **Step 2: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`.
- [ ] **Step 3: Check live:** add an event 2 minutes ahead with reminder `0`; the file appears in `~/.local/share/vesta/calendar/`, the notification shows on time. `cp` a `.ics` from another source into the folder: it shows up without reopening. Edit it, then `diff` against the copy: only owned lines changed. Delete both test events.
- [ ] **Step 4: Commit** `feat(phone): Calendar app`

---

### Task 6: Weather service and its settings

**Files:**
- Create: `services/lib/weather.js` (`.pragma library`), `services/Weather.qml`
- Modify: `core/Settings.qml` (`weatherPlace`, `weatherLat`, `weatherLon`, `weatherUnits`), `components/settings/PhonePage.qml` (a `Weather` section: a search `TextRow` → result list → pick; a ChoiceRow `Units` `°C` / `°F`; the line `Your city is sent to open-meteo.com.`)
- Test: `tests/tst_weather.qml`

**Interfaces:**
- Produces (pure, `weather.js`):
  - `geocodeUrl(name) -> string`, `forecastUrl(lat, lon, units) -> string` (exact URLs in Global Constraints; `""` for an empty name).
  - `parseGeocode(json) -> { name, label, lat, lon }[]`: `label` = name, admin1, country joined by `", "`, skipping empty parts; junk / no `results` = `[]`.
  - `parseForecast(json) -> { now: { temp, feels, humidity, wind, code, isDay }, hours: { time: "HH:MM", temp, code, isDay }[], days: { date: "YYYY-MM-DD", min, max, code, rain }[] } | null`: `null` when `error` is set or `current` is missing. `hours` = up to 12 entries from the hourly slot containing `current.time` (string compare on the hour prefix). Numbers rounded; a missing number is `null`, never `NaN`.
  - `isStale(cache, nowMs, lat, lon, units) -> bool`: true when no cache, place or units differ, or older than 1 800 000 ms.
  - `describe(code, isDay) -> { label, icon }`: WMO groups 0 Clear, 1–2 Partly cloudy, 3 Cloudy, 45/48 Fog, 51–57 Drizzle, 61–67 Rain, 71–77 Snow, 80–82 Showers, 85–86 Snow showers, 95–99 Thunderstorm; `icon` an MDI codepoint (`weather-sunny` / `weather-night` for clear by `isDay`, `weather-partly-cloudy` / `weather-night-partly-cloudy`, `weather-cloudy`, `weather-fog`, `weather-rainy`, `weather-pouring`, `weather-snowy`, `weather-lightning-rainy`); unknown = `{ label: "", icon: weather-cloudy }`.
- Produces (`Weather` singleton): `set: bool` (`Settings.weatherPlace !== ""`), `data` (parsed or `null`), `state: "idle" | "loading" | "ok" | "error"`, `fetchedAt`, `wantedBy: int` (like `Lyrics`); while `wantedBy > 0`, checks `isStale` at once and every 5 min and fetches; the cache file is read on start. `search(name)` → `results`, `searching`; `choose(result)` writes the four settings and refetches.

- [ ] **Step 1: Write the failing tests**

```qml
function test_urls() {
    compare(W.geocodeUrl("São Paulo, BR"), "https://geocoding-api.open-meteo.com/v1/search?name=S%C3%A3o%20Paulo%2C%20BR&count=6&language=en&format=json");
    compare(W.geocodeUrl("  "), "");
    verify(W.forecastUrl(18.52, 73.86, "f").endsWith("&forecast_days=7&temperature_unit=fahrenheit&wind_speed_unit=mph"));
    verify(W.forecastUrl(18.52, 73.86, "c").indexOf("fahrenheit") === -1);
}
function test_parseGeocode() {
    const j = JSON.stringify({ results: [{ name: "Pune", admin1: "Maharashtra", country: "India", latitude: 18.52, longitude: 73.86 }, { name: "X", country: "Y", latitude: 1, longitude: 2 }] });
    compare(W.parseGeocode(j)[0], { name: "Pune", label: "Pune, Maharashtra, India", lat: 18.52, lon: 73.86 });
    compare(W.parseGeocode(j)[1].label, "X, Y");
    compare(W.parseGeocode("{}"), []);
    compare(W.parseGeocode("nope"), []);
}
function test_parseForecast() {
    const hours = Array.from({ length: 14 }, (_, i) => "2026-11-03T" + String(10 + i).padStart(2, "0") + ":00");
    const j = {
        current: { time: "2026-11-03T14:30", temperature_2m: 27.6, apparent_temperature: 29.1, relative_humidity_2m: 60, weather_code: 2, is_day: 1, wind_speed_10m: 9.4 },
        hourly: { time: hours, temperature_2m: hours.map((_, i) => 20 + i), weather_code: hours.map(() => 3), is_day: hours.map(() => 1) },
        daily: { time: ["2026-11-03"], weather_code: [61], temperature_2m_max: [30.2], temperature_2m_min: [19.8], precipitation_probability_max: [70] }
    };
    const f = W.parseForecast(JSON.stringify(j));
    compare(f.now.temp, 28);
    compare(f.hours[0].time, "14:00");
    compare(f.hours.length, 10);          // only 10 slots left from 14:00
    compare(f.days[0], { date: "2026-11-03", min: 20, max: 30, code: 61, rain: 70 });
    delete j.current.wind_speed_10m;
    compare(W.parseForecast(JSON.stringify(j)).now.wind, null);
    compare(W.parseForecast(JSON.stringify({ error: true, reason: "bad" })), null);
    compare(W.parseForecast("junk"), null);
}
function test_isStale() {
    const c = { fetchedAt: 1000000, lat: 1, lon: 2, units: "c", data: {} };
    compare(W.isStale(c, 1000000 + 60000, 1, 2, "c"), false);
    compare(W.isStale(c, 1000000 + 1800001, 1, 2, "c"), true);
    compare(W.isStale(c, 1000000, 1, 2, "f"), true);
    compare(W.isStale(null, 0, 1, 2, "c"), true);
}
function test_describe() {
    compare(W.describe(0, true).label, "Clear");
    verify(W.describe(0, true).icon !== W.describe(0, false).icon);
    compare(W.describe(63, true).label, "Rain");
    compare(W.describe(96, true).label, "Thunderstorm");
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_weather|FAIL"`. Expected: FAIL, `weather.js` not found.
- [ ] **Step 3: Implement `weather.js`, `Weather.qml`, the settings keys and the PhonePage section.**
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`. In Settings → Phone, search `Pune`, pick it: `~/.config/vesta/settings.json` holds the place and coordinates.
- [ ] **Step 5: Commit** `feat(weather): Open-Meteo forecast for a city chosen in Settings`

---

### Task 7: Weather app and the home-screen glance

**Files:**
- Create: `components/phone/weather/WeatherApp.qml` (place name, big temperature with `°`, label and icon, feels-like / humidity / wind row, a horizontal strip of the next hours, the 7 days as rows with min–max bar and rain %, `Updated h:mm` and a refresh tap; `Set your city` + `Open settings` (`SettingsPanel.show("phone")`, closing a centred phone first) when not set; a quiet `Couldn't reach Open-Meteo` with the last data kept on error), `weather/WeatherGlance.qml` (icon + temperature, one line)
- Modify: `components/phone/HomeScreen.qml` (glance under the date, visible only when `Weather.set && Weather.data`; it holds `Weather.wantedBy` while shown), `components/phone/PhoneBody.qml` (`weather` entry, tint `"#3fa7d6"`), `components/phone/qmldir`

**Interfaces:**
- Consumes: `Weather` (Task 6), `describe()`.
- Produces: none for later tasks.

- [ ] **Step 1: Build the app and glance.** Units shown as `°` only (the unit is in Settings); wind `km/h` or `mph` by `Settings.weatherUnits`.
- [ ] **Step 2: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`.
- [ ] **Step 3: Check live:** open the phone: the glance appears after the first fetch; `~/.cache/vesta/weather.json` is written; closing and reopening within 30 min makes no new request (no new `curl` in `pgrep -a curl` / unchanged `fetchedAt`). Clear the place in settings: the glance hides and the app shows `Set your city`.
- [ ] **Step 4: Commit** `feat(phone): Weather app and home-screen glance`

---

### Task 8: Notes service

**Files:**
- Create: `services/lib/notes.js` (`.pragma library`), `services/Notes.qml`
- Modify: `core/Settings.qml` (`notesFolder`), `components/settings/PhonePage.qml` (a `Notes` section: `TextRow` `Notes folder`, placeholder `~/.local/share/vesta/notes`)
- Test: `tests/tst_notes.qml`

**Interfaces:**
- Produces (pure, `notes.js`):
  - `titleOf(text) -> string`: first non-blank line, leading `#`s and spaces stripped, cut to 60 chars; `"New note"` when blank.
  - `previewOf(text) -> string`: the next non-blank line after the title, cut to 80 chars, `""` if none.
  - `newName(date, existing: string[]) -> string`: `"YYYY-MM-DD HH-MM-SS.md"`, with `-2`, `-3`… before `.md` while the name is in `existing`.
  - `parseListing(out) -> { path, mtime, head }[]`: records `path\tmtime\0head\0`, sorted by `mtime` descending.
  - `saveTarget(openPath, typedPath) -> string`: the path a pending autosave writes to is always the note typed in (`typedPath`), never the one now open.
- Produces (`Notes` singleton):
  - `dir` (from `Settings.notesFolder`, `~` expanded, default `~/.local/share/vesta/notes`, `mkdir -p`), `notes` (listing), `refresh()` (run when the Notes app opens and after each own write): `["sh", "-c", 'for f in "$1"/*.md; do [ -f "$f" ] || continue; printf "%s\\t%s\\0" "$f" "$(stat -c %Y -- "$f")"; head -c 400 -- "$f"; printf "\\0"; done', "sh", dir]`.
  - `current: string` (open path, `""` = list), `text` (the editor's text), `dirty: bool`, `openNote(path)`, `newNote()` (creates the name, `current` = it, empty `text`), `edit(text)` (sets `dirty`, restarts the 600 ms save timer bound to that path), `leave()` (saves at once; removes the file with `["rm", "--", path]` if the text is blank), `trash(path)` (`gio trash`).
  - The open note is a `FileView` with `watchChanges: true`; an outside change reloads `text` when `!dirty`; when `dirty`, the next save wins (documented).

- [ ] **Step 1: Write the failing tests**

```qml
function test_titles() {
    compare(N.titleOf("\n\n## Shopping list  \nmilk\neggs"), "Shopping list");
    compare(N.titleOf("   \n"), "New note");
    compare(N.titleOf("x".repeat(100)).length, 60);
    compare(N.previewOf("# Title\n\nmilk\neggs"), "milk");
    compare(N.previewOf("Only"), "");
}
function test_newName() {
    const d = new Date(2026, 10, 3, 14, 5, 9);
    compare(N.newName(d, []), "2026-11-03 14-05-09.md");
    compare(N.newName(d, ["2026-11-03 14-05-09.md"]), "2026-11-03 14-05-09-2.md");
    compare(N.newName(d, ["2026-11-03 14-05-09.md", "2026-11-03 14-05-09-2.md"]), "2026-11-03 14-05-09-3.md");
}
function test_parseListing() {
    const out = "/n/a.md\t100\0A\nx\0/n/b.md\t200\0B\0";
    compare(N.parseListing(out).map(n => n.path), ["/n/b.md", "/n/a.md"]);
    compare(N.parseListing(out)[1], { path: "/n/a.md", mtime: 100, head: "A\nx" });
    compare(N.parseListing(""), []);
}
function test_saveTarget() {
    compare(N.saveTarget("/n/new.md", "/n/old.md"), "/n/old.md");
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "tst_notes|FAIL"`. Expected: FAIL, `notes.js` not found.
- [ ] **Step 3: Implement `notes.js`, `Notes.qml`, the setting and its row.** `openNote` and `newNote` call `leave()` on the previous note first.
- [ ] **Step 4: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`.
- [ ] **Step 5: Commit** `feat(notes): Markdown notes in a folder, autosaved`

---

### Task 9: Notes app

**Files:**
- Create: `components/phone/notes/NotesApp.qml` (list: title, preview, relative time (`Today 14:05`, `Yesterday`, `3 Nov`); `No notes yet`; a `+` button; tap opens), `notes/NoteEditor.qml` (sub view `"edit"`: a `Flickable` with a wrapping `TextEdit` in `Theme.fontFamily`, cursor kept in view; a top row with a delete glyph (confirm `Move to trash?`) and the save state `Saved` / `Saving…`)
- Modify: `components/phone/PhoneBody.qml` (`notes` entry, tint `"#f2c94c"`), `components/phone/qmldir`

**Interfaces:**
- Consumes: `Notes` (Task 8), `PhonePanel.enter("edit")`, `PhonePanel.sub`.
- Produces: `NotesApp.handleKey(event) -> bool`: in the list, `N` = new note, ↑/↓ + Enter to open. Leaving the `"edit"` sub view (Esc, back, home, closing the phone, pinning) calls `Notes.leave()` (via `onSubChanged` / `Component.onDestruction`).

- [ ] **Step 1: Build the app.** The editor takes focus on open (so a docked, focused phone types straight in); Esc is not consumed by `TextEdit`, so it reaches the phone and steps back to the list.
- [ ] **Step 2: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`.
- [ ] **Step 3: Check live** (keys only with a Vesta layer focused, lock check first): new note, type two lines, Esc: the list shows the title; the `.md` file has the text. Reopen, `echo more >> file` from a terminal: the editor shows `more`. New note, Esc without typing: no file left. Delete the test note: it is in the trash (`gio list trash://`), then empty it from the trash.
- [ ] **Step 4: Commit** `feat(phone): Notes app`

---

### Task 10: Docs, deps, install

**Files:**
- Modify: `docs/components/phone.md` (the four apps, where each keeps its files, the ring / snooze behaviour, "nothing rings while suspended or with the shell stopped", calendar timezone note and vdirsyncer pointer, weather privacy line, keys per app), `docs/core.md` (`Alarms`, `Calendar`, `Weather`, `Notes` service lines; `PhonePanel.sub` / `enter()`), `components/phone/deps` (Global Constraints line), `docs/ipc.md` (`open clock|calendar|weather|notes`)
- Test: `tests/install_test.sh` (already covers `phone`; check it still passes with the new deps)

- [ ] **Step 1: Write the docs and deps.**
- [ ] **Step 2: Run** `scripts/test.sh && scripts/smoke.sh`. Expected: all pass, `smoke: ok`.
- [ ] **Step 3: Install** `./install.sh --no-deps` (all components: `--components X` installs only X), restart the single `qs -c vesta`, and open each app once by IPC (`open clock`, `calendar`, `weather`, `notes`). No QML errors in the log.
- [ ] **Step 4: Commit** `docs(phone): round 2 apps`

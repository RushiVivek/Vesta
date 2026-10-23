# Idle & power — design

*Date: 2026-10-24. Vesta stage 1, step 2 of "quick settings + settings"
(see `2026-10-23-quick-settings-design.md`). Step 3, the Settings page, will
give every setting below a UI; until then they live in `settings.json`.*

## Intent

Today nothing happens when the user walks away: hypridle isn't installed as
a running service and has no config, so the laptop never locks, dims or
sleeps on idle; SUPER+L runs `loginctl lock-session`, which nothing answers;
closing the lid suspends (systemd's default) without locking. Vesta takes
over that job — the user chose Vesta running the idle timers over hypridle —
so that leaving the laptop, or closing it, always ends locked, and on
battery ends asleep.

## Goals (user-decided unless marked)

New component **`idle`** (`components/idle/`), installable on its own, no UI.

**Idle steps** (times in minutes; reset by any input):

| | Plugged in | On battery |
|---|---|---|
| Screensaver + lock (`darwan saver`) | 10 | 5 |
| Screen off | — (Darwan turns a lock nobody touches off after 5 min by itself, `saver.screen_off_locked`) | 7 |
| Suspend / hibernate | never | 15 |

- What sleep does on idle is a setting: **suspend** (default) or
  **hibernate**.
- `darwan saver` shows the lock theme's screensaver and then locks (Darwan's
  `saver.lock_after`, default: at once); Vesta only decides *when*.
- Screen off: `hl.dsp.dpms({ action = "off" })` through `Hypr.dispatch`;
  any input turns screens back on (`action = "on"`).
- Switching between AC and battery takes effect immediately (the new
  times apply from the current idle stretch).

**Lid** — its own setting: **suspend** (default) or **hibernate**. Closing
the lid locks (Darwan) and then suspends or hibernates, plugged in or not.
Vesta takes the lid over from logind by holding a
`systemd-inhibit --what=handle-lid-switch --mode=block` while it runs, and
watches UPower's `LidIsClosed` (present on this machine). When Vesta isn't
running, logind's own lid handling (suspend) applies again.
- **With an external monitor connected, closing the lid does nothing**
  (user-decided; the same as logind's `HandleLidSwitchDocked=ignore` here),
  so the laptop keeps running on the big screen. "External monitor" =
  Hyprland has a monitor other than the built-in `eDP-*` *(Claude's call:
  Hyprland's monitor list, which changes live, rather than logind's
  `Docked`)*. Unplugging the last external monitor while the lid is closed
  then locks and sleeps as a lid close would *(Claude's call)*. What the
  built-in screen does while the lid is closed is left to the user's
  Hyprland config.

**Locking for others:**
- `loginctl lock-session` (SUPER+L, and anything else that asks) →
  `darwan lock`. Vesta listens for the session's `Lock` signal on the
  system bus (session id from `$XDG_SESSION_ID`, here `2`).
- **Before any sleep** (idle, lid, a menu, `systemctl suspend`): lock first
  and let the machine sleep only once the lock is up — Vesta holds a logind
  `sleep` **delay** inhibitor, and on `PrepareForSleep(true)` runs
  `darwan lock`, then releases the inhibitor; it takes a new one after
  resume (`PrepareForSleep(false)`), then runs `darwan resumed` and turns
  screens on. Same behaviour as Darwan's documented hypridle setup
  (`before_sleep_cmd`, `inhibit_sleep = 3`, `after_sleep_cmd`).
- **"The lock is up"** *(Claude's call, from Darwan's source)*:
  `darwan lock` starts Darwan's lock supervisor, waits 1.5 s to see it
  didn't die, prints "Locked …" and exits 0; nothing reports the session
  lock itself. So the before-sleep lock runs **`darwan lock --for-sleep`**
  (Darwan's option for exactly this: a black lock at once, the theme
  loads after wake), waits for it to exit, then 0.5 s more, then lets the
  sleep go. ~2 s fits logind's 5 s delay limit (`InhibitDelayMaxUSec`,
  not changed). Sleeps Vesta starts itself (idle, lid, critical battery)
  do the same lock-and-wait *before* calling `systemctl suspend/hibernate`,
  so they never race the delay limit. Sleeps started elsewhere (a menu,
  `systemctl suspend`) get the same best effort within 5 s — what
  hypridle's documented setup gives too.

**Caffeine** (existing `Caffeine.on`) pauses every idle step. It does
**not** affect the lid (user-agreed: caffeine is easy to leave on, and a
laptop kept awake in a bag overheats and drains).

**Lid stays awake** (user-requested, a separate switch for keeping the
laptop running with the lid closed):
- **not a tile** (user-decided: rarely used, tiles are for daily things):
  the Caffeine tile gets a **›** (as Wi-Fi/Bluetooth) opening a small
  **"Stay awake"** page in quick settings with switches for **Caffeine**,
  **Lid stays awake**, and the two **smart caffeine** options (fullscreen,
  media; these write their `settings.json` keys). The › and the page's
  idle-only switches appear only when the `idle` component is installed;
- while it's on, the Caffeine tile's subtitle says "Lid stays awake" (and
  the tile looks on), so it's never on unnoticed *(Claude's call)*;
- while on: closing the lid **locks but doesn't sleep**, and the idle
  **sleep** step is skipped (idle lock and screen-off still happen);
- **critical battery still acts** (hibernate at 5 % by default), so a
  forgotten switch can't run the battery flat;
- resets to off when the shell restarts *(Claude's call, as caffeine)*;
- with an external monitor connected the lid already does nothing.

Other apps' idle inhibitors (a browser playing video) are respected too
(`IdleMonitor.respectInhibitors`).

**Smart caffeine** (user-approved defaults):
- while a window is **fullscreen** on any monitor: stay awake — on;
- while **any media is playing** (MPRIS): stay awake — off.

**Battery rules** (user-approved defaults; only while discharging):
- **power saver** below **20 %**: switch the power profile to power saver;
  *(Claude's call)* the previous profile comes back when the charger is
  plugged in (only if the user hasn't changed it meanwhile);
- **low** at **15 %**: a notification ("Battery low · 15 %");
- **critical** at **5 %**: a critical notification, then the critical
  action — **hibernate** (default), suspend, or nothing. *(Claude's call)*
  a 60 s grace before the action, cancelled by plugging in; the
  notification says so.
- each warning fires once per discharge (re-armed by charging above the
  threshold).

## Settings (`settings.json`, flat keys; defaults)

| key | default | values |
|---|---|---|
| `idleAcLock` | 10 | minutes, 0 = never |
| `idleBatteryLock` | 5 | minutes, 0 = never |
| `idleBatteryScreenOff` | 7 | minutes, 0 = never |
| `idleBatterySleep` | 15 | minutes, 0 = never |
| `idleSleepAction` | `"suspend"` | `"suspend"`, `"hibernate"` |
| `lidAction` | `"suspend"` | `"suspend"`, `"hibernate"` |
| `smartCaffeineFullscreen` | true | bool |
| `smartCaffeineMedia` | false | bool |
| `batteryPowerSaverBelow` | 20 | percent, 0 = never |
| `batteryLow` | 15 | percent, 0 = never |
| `batteryCritical` | 5 | percent, 0 = never |
| `batteryCriticalAction` | `"hibernate"` | `"hibernate"`, `"suspend"`, `"none"` |

("Lid stays awake" is deliberately not a saved setting: it starts off.)

Times are from the start of idling, not from the previous step (as in the
table); a step whose time is not after the previous one's just happens with
it *(Claude's call)*.

## Non-goals

- The Settings page (step 3), the power screen, per-mode idle behaviour.
- Dimming before the screensaver; DMS-style fade-to-lock.
- Charge limits (this battery has no threshold file).
- Changing logind's or Darwan's config files, or `~/.config/hypr`.

## Anti-goals

- Ever sleeping before the lock is on screen.
- A sleep or lock the user can't stop by moving the mouse before it happens
  (input always resets idle).
- Fighting another idle daemon *(Claude's call)*: while hypridle is
  running (checked at start and every 30 s), Vesta's idle timers, its
  answer to `loginctl lock-session` and its before-sleep lock step aside
  (hypridle does those) and a warning is logged once; the lid takeover and
  the battery rules keep running (hypridle does neither). When hypridle
  stops, Vesta takes those parts back.
- Losing the lid entirely: if Vesta stops, logind handles the lid again
  (the inhibitor dies with the process).
- A low-battery notification spam: once per discharge per threshold.

## Constraints

- Hibernate is set up on this machine (checked 2026-10-24: 20 GB swap
  partition, `resume=` matches, systemd initramfs, no lockdown, logind
  `CanHibernate=yes`, NVIDIA 615 open driver with kernel suspend
  notifiers). The user will test a real hibernate themselves. **Never
  reboot, suspend or hibernate the machine to test without asking.**
- Hyprland has `misc.allow_session_lock_restore = true` (Darwan needs it).
- Tools present: `systemd-inhibit`, `gdbus`/`dbus-monitor`, `darwan`,
  `powerprofilesctl`/UPower.
- Follow the repo's patterns: pure logic (stage times per power source,
  battery-rule state machine, profile restore) in `.js` with qmltestrunner
  tests; services in `services/`; a `qmldir` per folder; `smoke.sh` clean;
  docs in `docs/components/idle.md`.
- Notifications go through `notify-send` (so they work with any
  notification daemon, and Vesta's when installed).

## Left to the builder

How the D-Bus signals are read (`gdbus monitor` vs `dbus-monitor`, one
process or two), exact notification wording, how the grace countdown is
shown, and how to test the sleep paths without sleeping the machine
(e.g. `systemd-inhibit --list` to see the inhibitors, a fake
`PrepareForSleep` is not possible — test the lock step by invoking the same
function directly).

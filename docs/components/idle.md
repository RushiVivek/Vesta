# Idle

Locks, turns screens off and sleeps when you leave the computer, answers
`loginctl lock-session`, locks before every sleep, takes the lid over from
logind and runs the battery rules. No UI of its own; its switches live on
quick settings' "Stay awake" page (the › on the Caffeine tile).

## Behaviour

| | Plugged in | On battery |
|---|---|---|
| Screensaver + lock (`darwan saver`) | `idleAcLock` (10 min) | `idleBatteryLock` (5 min) |
| Screens off | Darwan's own, once locked | `idleBatteryScreenOff` (7 min) |
| Suspend / hibernate (`idleSleepAction`) | never | `idleBatterySleep` (15 min) |

Times count from the start of idling; a step set no later than the one
before happens with it. Any input starts over.

- **Pauses:** caffeine, other apps' idle inhibitors (a browser playing
  video), and smart caffeine — a fullscreen window, not a maximised one (`smartCaffeineFullscreen`,
  on) or any media playing (`smartCaffeineMedia`, off). "Lid stays awake"
  only skips the sleep step.
- **`loginctl lock-session`** (SUPER+L) locks with Darwan (`Logind.qml`).
- **Before any sleep**, whoever starts it, Vesta locks first: it holds a
  logind "delay" inhibitor and lets go once `darwan lock --for-sleep` is up
  (logind waits up to 5 s).
- **Lid** (`Lid.qml`): closing it locks, then `lidAction` (suspend /
  hibernate); does nothing while a monitor other than the built-in `eDP-*`
  is connected; locks only with "Lid stays awake". Vesta holds logind's lid
  switch while it runs.
- **Battery** (`BatteryRules.qml`, while discharging, once per discharge):
  power saver below `batteryPowerSaverBelow` (the old profile comes back on
  charging unless you changed it), a warning at `batteryLow`, and at
  `batteryCritical` a warning then `batteryCriticalAction` after 60 s unless
  you plug in.
- **hypridle:** while it runs (checked every 30 s) it does the idle steps,
  the lock-session lock and the before-sleep lock; Vesta keeps the lid and
  the battery rules.
- Every helper process (`systemd-inhibit`) dies with the shell
  (`setpriv --pdeathsig`), so a stopped or crashed Vesta hands the lid and
  sleep straight back to logind.

## Services used

`Session` (lock, saver, lock-then-sleep, screens), `Caffeine`, `Media`,
`Battery`, `PowerProfile`, `Settings`, `Hypr`; logic in
`services/lib/idle.js`, tested in `tests/tst_idle.qml`.

## Dependencies

`deps` (pacman): Quickshell, systemd, UPower, libnotify (`notify-send`),
glib2 (`gdbus`), util-linux (`setpriv`). `aur`: `darwan-bin`, only when no
`darwan` command exists.

## Test hooks

So nothing ever locks or sleeps the real session while testing:

- `VESTA_LOCK_COMMAND` — run (through `sh -c`) instead of every Darwan lock,
  e.g. a Darwan test lock: `env DARWAN_DATA_DIR=~/Scripts/Others/darwan ~/Scripts/Others/darwan/target/release/darwan lock --unlock-after 8`.
- `VESTA_SLEEP_COMMAND` — run with `suspend`/`hibernate` appended instead of
  the sleep command (`suspendCommand` / `hibernateCommand` from Settings,
  default `systemctl suspend` / `systemctl hibernate`), e.g. `echo would >> /tmp/sleep.log`.

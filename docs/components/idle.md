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

*(Filled in as the parts land.)*

## Test hooks

So nothing ever locks or sleeps the real session while testing:

- `VESTA_LOCK_COMMAND` — run (through `sh -c`) instead of every Darwan lock,
  e.g. a Darwan test lock: `env DARWAN_DATA_DIR=~/Scripts/Others/darwan ~/Scripts/Others/darwan/target/release/darwan lock --unlock-after 8`.
- `VESTA_SLEEP_COMMAND` — run with `suspend`/`hibernate` appended instead of
  `systemctl`, e.g. `echo would >> /tmp/sleep.log`.

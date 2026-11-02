# Power screen

A ring of six actions in the middle of the focused monitor, over a dimmed desktop:

| Letter | Action | Runs |
|---|---|---|
| L | Lock | `darwan lock` (as the idle lock) |
| U | Suspend | lock with Darwan, then `suspendCommand` (as idle sleep) |
| H | Hibernate | lock with Darwan, then `hibernateCommand` |
| S | Shut down | `shutdownCommand` |
| R | Reboot | `rebootCommand` |
| E | Log out | `logoutCommand` |

The last three default to hyprshutdown, which closes apps cleanly before Hyprland exits:
`hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff'`, the same with `'Restarting...'` / `systemctl reboot`, and `hyprshutdown -t 'Logging out...'`. Set your own in Settings > Power or `settings.json` (e.g. add `--vt 2` for NVIDIA + SDDM).

## Choosing

Nothing runs on a single press. Hold an option for `powerHold` seconds (default 1, Settings > Power): its outline fills, and it runs when full. Letting go early cancels.

- **Keyboard**: hold its letter; or move with the arrow keys (←/→ and Tab/Shift+Tab go round the ring; ↑/↓ go to the option straight above or below, and do nothing when there is none) and hold Enter or Space.
- **Mouse**: hovering selects; hold the button on an option. Sliding off it cancels.
- **Closing**: Esc, a click on the dim, or a click on another monitor.

## Opening

```sh
qs -c vesta ipc call power toggle   # also: open, close
```

For example in your Hyprland binds:

```lua
hl.bind("SUPER + X", hl.dsp.exec_cmd("qs -c vesta ipc call power toggle"))
```

Quick settings shows a power button next to the gear when this component is installed.

## Modes

The screen moves in as choreography kind `power` (Normal: a fade with a small slide), so a mode can restyle its entrance.

## Testing

`VESTA_POWER_COMMAND` runs (through `sh -c`, with `shutdown`/`reboot`/`logout` appended) instead of ending the session; with `VESTA_LOCK_COMMAND` and `VESTA_SLEEP_COMMAND` (see [idle](idle.md)) nothing on the screen touches the real session.

## Install

`./install.sh --components power`. Needs `hyprshutdown` for the default commands and Darwan (AUR `darwan-bin`) for Lock, Suspend and Hibernate; without Darwan, suspend and hibernate refuse with a notification rather than sleeping unlocked.

The logic (actions, letters, arrow steps, hold time, commands) is in `services/lib/power.js`, tested by `tests/tst_power.qml`.

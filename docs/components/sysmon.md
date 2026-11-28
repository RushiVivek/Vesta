# System monitor

A full-screen task manager on the focused monitor, in two pages switched with the tabs at the top (or Tab / Shift+Tab). It always opens on **Apps**. Nothing is read while it's closed, and each page reads only while it's showing (once a second).

## Apps

Your own processes (not root's), grouped by app, heaviest first:

- **Apps**: everything with a window. A process belongs to its nearest ancestor (itself included) that owns a Hyprland window, so Zen's content processes sit under Zen, a shell and what runs in it sit under kitty, and a game started by Steam gets its own row because it has its own window. Windows of the same class share a row (two kittys are one "kitty"). The row shows the app's desktop entry name and icon.
- **Background**: everything else, grouped by process name (all `pipewire` processes are one row).

Each row shows CPU (a share of the whole machine, 0–100 %) and RAM (resident memory; a group's is the sum of its processes, so shared memory can count twice). Expand a row to see each process with its PID. Click **Name**, **CPU** or **RAM** to sort by it, and again to reverse.

The strip under the list describes the selected row: its PID, parent PID, thread count, state (Sleeping, Running, …), how long it has been running, and the full command it was launched with (drag over it to select and copy). For an app it's the process that owns the window; for a background group, the one started first. A process with no command line (a kernel thread or a zombie) shows its name in brackets.

Typing anywhere goes into the search field. It matches app names, process names, or a PID exactly; an app kept only because one of its processes matches shows expanded. A new search selects the first row that itself matches: the process, never the app shown only because of it (Delete on the app would close all of it).

The selection stays on the same app or process while the list reshuffles. If it disappears, the row now in its place is selected, never something further away.

### Keys

| Key | Does |
|---|---|
| ↑ / ↓ | move |
| → / ← | expand / collapse (← on a process goes to its app) |
| Enter | expand or collapse |
| Delete | **Close**: asks nicely (SIGTERM) |
| Shift+Delete | **Force kill** (SIGKILL) |
| Esc | clears the search; closes the monitor when it's empty |
| Tab / Shift+Tab | the other page |

Right-click a row for the same two actions; hovering a row shows them as buttons at its right end.

### What a kill hits

- **Close** on an app sends SIGTERM to its window owners, so the app shuts its own children down. On a background group, to all of its processes.
- **Force kill** sends SIGKILL to every process in the group.
- On an expanded process row, both act on that process only.

There's no confirmation. A row whose processes are gone fades out; one still there 3 seconds after a close says *Still running: Shift+Delete to force*. A kill that fails says *Couldn't end it* on the row.

**Protected**: Vesta itself and Hyprland are listed but can't be killed from here (killing either ends the screen doing the killing, or the session). Their rows show *Protected* in place of the buttons.

## Hardware

Cards with the current reading large and a 60-second graph (starting empty each time the page opens):

- **CPU**: usage, package temperature, average frequency, and fan speeds when the laptop reports them.
- **GPU** (NVIDIA): usage, temperature, VRAM. It's read with `nvidia-smi` only when the card is already awake (`/sys/bus/pci/devices/<gpu>/power/runtime_status` isn't `suspended`): asking a sleeping card would wake it and cost battery, so it shows **Asleep** instead. No NVIDIA card or no `nvidia-smi`: the card is left out.
- **Memory**: RAM used / total (total − available) and swap.
- **Disks**: each real filesystem (ext4, btrfs, xfs, f2fs, bcachefs; one line per device), and the NVMe temperature.

Temperatures turn the urgent colour from 85 °C (CPU) and 80 °C (GPU, NVMe).

## Opening

```sh
qs -c vesta ipc call sysmon toggle   # also: open, close
```

For example in your Hyprland binds (`~/.config/hypr/vesta/panels.lua`):

```lua
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("qs -c vesta ipc call sysmon toggle"))
```

Also from quick settings (click the CPU / memory / temperature row) and the launcher (*Open system monitor*). Like the launcher, it closes the other Vesta panels first and shows once they've gone, because Hyprland hands the keyboard to the window underneath when a keyboard-holding layer goes away under another one.

Closes with Esc (search empty), the toggle key, a click outside the panel, or a click on another monitor. A left click on the bar only closes it (nothing on the bar reacts); a right-click on a tray icon opens its menu over the monitor without closing it.

## Modes

Choreography kind `sysmon` (`fadeSlide` in Normal), so a mode can theme how it comes and goes.

## Inside

- `services/SysmonPanel.qml`: open / page / waiting; `services/Processes.qml`: the grouped list and kills; `services/Hardware.qml`: the Hardware readings.
- `services/lib/sysmon.js` (parsing, grouping, sorting, search, selection, kill targets) and `services/lib/hardware.js` (sensor parsing), tested in `tests/tst_sysmon.qml` and `tests/tst_hardware.qml`.
- `services/lib/procs.sh` reads every process in one go (plus the uptime and clock rate for running times); the selected process's command line is read from `/proc/<pid>/cmdline` only when the selection moves to a new process; `services/lib/hardware.sh` reads hwmon, the GPU's sleep state and `df`, and never runs `nvidia-smi` itself.
- Kills run `kill -TERM|-KILL -- <pids>` as an argument list, never a shell string.

## Dependencies

`deps` (pacman names): Quickshell, util-linux, findutils, gawk, coreutils. `nvidia-smi` (from the NVIDIA driver) is optional.

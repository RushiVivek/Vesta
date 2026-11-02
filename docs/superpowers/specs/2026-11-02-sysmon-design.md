# System monitor — design

*Date: 2026-11-02. Vesta stage 1. Replaces reaching for btop. User-decided
unless marked "Claude's call". The user said "start" before the Hardware page
was discussed, so everything about that page is Claude's call.*

## Intent

The user opens btop for three things, most important first:

1. **Killing apps**: one they already want gone, or one they notice eating
   RAM or CPU.
2. **Seeing what uses the most** RAM / CPU, out of curiosity.
3. **CPU and GPU temperatures while gaming**: they alt-tab out briefly to
   look, so nothing has to show on top of a game.

btop works; they don't like how it looks. They want a full-screen, phone-style
Vesta screen instead.

Success: open it, the heavy app is at the top (or a few typed letters find
it), one key asks it to close, another force-kills it. Alt-tab out of a game,
open it, read CPU and GPU temperature at a glance.

## Goals

One new component, **`sysmon`** (`components/sysmon/`), installable on its own
like every component. Full screen on the focused monitor, like the power
screen and the app grid. **Two pages** (user picked this from three layouts):
**Apps** and **Hardware**, switched with tabs at the top (and Tab /
Shift+Tab). It opens on Apps (Claude's call).

### Apps page

- **Grouped by app, expandable** (user: "like Windows Task Manager"). Each app
  is one row with its total CPU and RAM; expanding it shows its individual
  processes with their own CPU, RAM and PID.
- **Two sections** (Claude's call, borrowed from Task Manager): **Apps**
  (anything with a window) and **Background** (everything else), so real apps
  aren't buried under system processes.
- **Grouping rule** (Claude's call; cgroups don't help here because every
  process sits in the session scope):
  - A process with a Hyprland window (`hyprctl clients` gives each window's
    pid) roots an app. Every process belongs to its nearest ancestor (itself
    included) that owns a window. So Zen's content processes sit under Zen,
    a shell and what runs in it sit under kitty, and a game started by Steam
    gets its own row because it has its own window.
  - Apps are grouped by window class: two kitty instances are one "kitty"
    row with both trees under it.
  - Background processes are grouped by process name (the `comm`): ten
    `pipewire`-ish processes with the same name make one row, expandable to
    each PID.
- **Name and icon**: an app row uses the desktop entry matching its window
  class (name and icon, the same lookup the launcher and overview use),
  falling back to the class. Process rows show the process name and PID.
- **Only the user's own processes** (Claude's call): root's processes can't be
  killed without privileges, and they would only add noise.
- **Columns**: name, CPU %, RAM. CPU % is a share of the whole machine
  (0–100 % across all 16 threads, like Task Manager, not btop's per-core
  1600 %). RAM is resident memory (RSS); a group's RAM is the sum of its
  processes (Claude's call; shared memory may be counted twice, which is
  fine for "what's heavy").
- **Sorting**: heaviest first. Clicking a column header sorts by it, and
  clicking again reverses. Default is CPU (Claude's call). Rows keep their
  order *within* a refresh, and the **selection follows the app or process,
  not the row position**, so a list reshuffling never moves the selection
  onto something else just before a kill.
- **Search**: a search field at the top; typing anywhere on the page goes
  into it (like the launcher). It filters by app name, process name or PID.
  A group whose child matches stays shown and expands.
- **Refresh**: once a second while the Apps page is open; nothing runs while
  the monitor is closed (Claude's call, same spirit as `SysStats.wanted`).

### Killing

- **Two actions** (user: keybinds for both):
  - **Close**: asks nicely. Sends SIGTERM to the app's root processes (the
    window owners) so the app shuts its own children down. On an expanded
    process row it targets just that process.
  - **Force kill**: SIGKILL to every process in the group (or just the
    selected process).
- **Keys** (Claude's call): **Delete** = close, **Shift+Delete** = force kill.
  Arrow keys move; → / ← expand and collapse; Enter toggles expand; Esc
  clears the search, or closes the monitor when it's empty.
- **Mouse**: right-click a row for a small menu, Close / Force kill (like the
  launcher's actions menu). Hovering a row shows the two actions as icons at
  its right end (Claude's call).
- **No confirmation** (Claude's call; the user didn't object): force kill
  already needs a different key. The row fades out when its processes are
  gone, and if a close request leaves the app still running after a few
  seconds the row says "Still running: Shift+Delete to force" (Claude's
  call).
- **Protected** (Claude's call): Vesta's own process and Hyprland are listed
  but can't be killed from here. Their kill actions are disabled, with the
  tooltip "Protected", because killing either ends the session or the screen
  doing the killing.
- A kill that fails (permission, already gone) shows a short message on the
  row and changes nothing else.

### Hardware page (Claude's call throughout)

Big rounded cards, phone-settings style, each with the current value large,
details small, and a 60-second line graph of history:

- **CPU**: usage %, package temperature, current average frequency; fan speeds
  (this laptop's `hp` hwmon has two fans) under it when readable.
- **GPU** (NVIDIA): usage %, temperature, VRAM used / total. Read with
  `nvidia-smi` **only while the Hardware page is open, and only when the GPU
  is awake**: `/sys/bus/pci/devices/<gpu>/power/runtime_status` is checked
  first, and a GPU that is `suspended` shows **"Asleep"**. `nvidia-smi` would
  otherwise wake the dGPU and cost battery. No NVIDIA GPU or no `nvidia-smi`:
  the card is left out. The Intel iGPU has no usage reading without root and
  is not shown.
- **Memory**: RAM used / total (used = total − available, as `SysStats`
  counts it) and swap used / total.
- **Disks**: each mounted real filesystem (`/`, `/home` on this machine) used /
  total, plus the NVMe temperature.
- **Graphs** start empty each time the monitor opens; history isn't kept
  while it's closed. Refresh once a second.
- Temperatures turn the urgent colour from 85 °C (CPU) / 80 °C (GPU, NVMe).

### Opening it

- IPC: `qs -c vesta ipc call sysmon toggle`. Suggested bind:
  **Ctrl+Shift+Escape** (Task Manager's key; free in the user's config). Like
  the launcher, the user adds it to their `binds/applications.lua`.
- **Quick settings**: the CPU / RAM / temp row becomes clickable and opens the
  monitor, closing quick settings (the teaser was always meant to do this).
  The row only becomes a button when `sysmon` is installed.
- **Launcher**: a Vesta command row, "Open system monitor" (only when
  installed), next to the other Vesta commands.
- Closes with Esc (search empty), the toggle key, or a click outside the
  content. Opens after other Vesta panels have closed, the same way the
  launcher waits (`LauncherPanel.showing`), because of Hyprland's keyboard
  hand-off when a layer unmaps.

## Non-goals

- Root processes, changing priority (nice), CPU affinity, suspending a
  process: not asked for.
- An overlay readout on top of games (the user alt-tabs).
- Network and disk I/O rates, per-core graphs, history while closed.
- Settings-page options: no settings this round.

## Anti-goals

- Killing the wrong thing because the list reshuffled under the selection.
- Waking the NVIDIA GPU, or polling anything at all while the monitor is
  closed.
- A dense btop clone. It should read like a phone settings screen.

## Constraints

- Follows `docs/core.md`: the component reads services and never talks to the
  system directly. New services: `SysmonPanel` (open state, `toggle()`,
  `close()`, the 300 ms guard), `Processes` (process list, grouping and
  kills, reading only while `wanted`), and `Hardware` (the Hardware page's
  readings, only while `wanted`). `SysStats` stays as is for quick settings.
- Parsing and grouping live in `services/lib/sysmon.js` with `tst_sysmon.qml`
  tests: `/proc/<pid>/stat` parsing (including names with spaces and
  parentheses), CPU deltas, grouping by nearest windowed ancestor, sorting,
  search filtering, the protected rule, and the nvidia-smi / hwmon parsing.
- One reader process per refresh for the process table (not one per PID), so
  a refresh with ~500 processes stays cheap.
- Kills go through a small, list-form `kill` call (no shell string with PIDs
  spliced in).
- New choreography kind `sysmon` in Normal (`fadeSlide`, like `power`), so
  other modes can theme it later.
- Theme colours, font and sizes from `Theme`; works in light and dark and
  every palette. Small, readable files; a `qmldir`; component guide
  `docs/components/sysmon.md`; `install.sh` knows the component.

## Left to the builder

Exact card and row sizes, graph styling, the reader script (awk over
`/proc/*/stat` or similar), how expansion state is kept across refreshes, and
the exact wording of messages, all within the rules above.

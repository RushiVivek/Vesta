# Overview, Alt+Tab and hot corners — design

*Date: 2026-10-28. Vesta stage 1. Replaces the hyprexpo plugin (used today,
on SUPER+TAB, 2 columns), plus the unused Hyprspace and hyprtasking plugins.
User-decided unless marked "Claude's call".*

## Intent

The user loves niri's overview: the zoom-out animation, how easy it is to
use, dragging windows between workspaces, and niri's hot corners. Today they
use hyprexpo to hop quickly between the 5-6 workspaces they work in, and
sometimes to drag a window to another workspace. They jump to far
workspaces with SUPER+1-9, so the overview doesn't need to do that job. They
didn't like Hyprspace's look.

They want **three separate views, not one view doing three jobs**:

1. **Alt+Tab**: a window switcher.
2. **Focus view**: one workspace in the middle, niri-style.
3. **Grid view**: several workspaces at once, hyprexpo-style.

They also want **hot corners**, on all four corners, each doing an action
they pick.

A throwaway browser prototype of the focus view
(`.superpowers/brainstorm/*/content/focus-view-live.html`, not committed)
"feels okay" to the user: zoom out on open, scroll or ↑/↓ between
workspaces, click to go, drag a window onto a neighbour, and an empty
workspace always waiting at the bottom. The real thing follows that feel.

Success: SUPER+TAB (or a hot corner) opens a focus view that feels like
niri's; the grid replaces hyprexpo for quick hops; a quick tap of Alt+Tab
flips to the previous window without anything flashing on screen.

## Goals

Two new components, each installable on its own like every component:

- **`overview`** (`components/overview/`): focus view, grid view, Alt+Tab.
- **`hotcorners`** (`components/hotcorners/`): the four corners. Its own
  component because its actions go beyond the overview *(Claude's call)*.
  Without `overview` installed, the overview actions are simply not offered.

### Works with every Hyprland layout

The overview never tiles anything itself *(Claude's call)*. Cards show live
pictures of the real windows where Hyprland put them (positions and sizes
from Hyprland). Dropping a window on another workspace only asks Hyprland to
move it there (`movetoworkspacesilent`), and whatever layout is active
(dwindle today; master, scrolling, plugins…) places it. Nothing in the
overview depends on which layout is in use.

### Monitors

Each monitor is separate. The focus view, grid and Alt+Tab open only on the
focused monitor and only show that monitor's workspaces and windows. The
user has one screen right now; multi-monitor is tested with a virtual
monitor (`hyprctl output create headless`).

### Focus view (niri-style)

- **Opening:** the desktop zooms out into a card in the middle of the screen
  (roughly half size, tuned after trying), over a dimmed or blurred backdrop.
  The workspace above and below peek in at the top and bottom edges.
  Workspaces are this monitor's in number order, plus **one empty workspace
  always at the end**, so a window can be dropped onto a fresh one.
  **Its number is the highest workspace number in use plus one** (user:
  with 1, 2 and 5 in use, the empty one is 6, not 3), counting every
  monitor so it never lands on another monitor's workspace *(counting every
  monitor: Claude's call)*. Special workspaces don't count.
- **Moving:** scroll or ↑/↓ (also k/j) slides the next workspace to the middle.
- **Going:** click a window (goes to its workspace and focuses it), click a
  card's background, or Enter (goes to the selected workspace). Zooms back in.
- **Cancel:** Esc, or the same key/command that opened it. Zooms back into
  the workspace that was open, unchanged.
- **Dragging:** drag a window onto the card above or below to move it there.
  Holding it near the top or bottom edge slides further along.
- **Keys:** Shift+↑/↓ moves the focused window of the selected workspace to
  the workspace above/below *(Claude's call: which window moves)*.
- Takes the keyboard while open so keys reach it.

### Grid view (hyprexpo-style)

- All this monitor's workspaces as live cards at once. Arrows or hjkl move
  the selection, Enter or click goes there, Esc cancels. Drag a window
  between cards. Shift+arrows move the focused window of the selected card
  to the neighbouring card.
- **Which workspaces and what shape** (a setting):
  - **Auto** (default): the workspaces with windows, the current one even if
    empty, and one empty one at the end. The shape follows the count: up to
    4 → 2×2, 5-6 → 3×2, 7-9 → 3×3 (more → more rows) *(shape rule: Claude's
    call)*. The empty one at the end follows the same numbering rule as the
    focus view. The user found 3×3 too big with empty cards and 2×2 too small for
    their usual 5-6.
  - **Fixed**: the user sets columns × rows; it always shows workspaces 1…N,
    empty ones included. With several monitors, numbers that live on another
    monitor are skipped (not shown as empty slots) *(Claude's call)*.
- Opening/closing animation: the desktop shrinks into its card and back.

### Alt+Tab

- **Quick tap** of Alt+Tab goes straight back to the previously focused
  window, **with no popup at all**.
- **Holding Alt**: the popup appears after a short delay (~150 ms, tuned
  after trying) *(Claude's call)*. It lists windows most recently used first,
  with live thumbnails, app icon and title *(icon and title: Claude's call)*.
  Tab moves forward, Shift+Tab back, releasing Alt switches to the selected
  window, Esc cancels.
- **Two scopes** (like niri), switched while the popup is open by one key
  (default the backtick, Alt+\` while holding Alt; *Claude's call*):
  - **All workspaces** (default): every window on **this monitor**.
  - **This workspace**: only the current workspace's windows.
  - Windows in special workspaces are **left out** of both scopes for now
    (user).
- Picking a window on another workspace goes to that workspace.
- The recently-used order is kept by the shell from Hyprland's focus events.
- **Risk to spike first:** catching the Alt release reliably and never
  flashing the popup on a quick tap. Most likely shape: the bind calls
  `ipc call overview alttab`, the shell takes the keyboard at once with an
  invisible surface, and shows it only if Alt is still held after the
  delay. Prove this before building the rest of Alt+Tab.
- **If that fails** *(Claude's call)*: keep the behaviour exactly (quick tap
  = previous window, no popup; release Alt = switch) and pay with more
  pasted Hyprland config instead, e.g. a submap entered on ALT+TAB with a
  release bind on Alt calling the shell. Never trade the behaviour away for
  an easier build.

### Hot corners

- All four corners of every monitor. Each corner has an action (setting):
  nothing · focus view · grid view · toggle a special workspace (name) ·
  open an app or bring it forward if running (desktop entry; reuses
  `AppFocus.bringForward`) · run a command.
- Defaults: top-left = focus view, the rest = nothing.
- Triggered when the pointer reaches the corner; not re-triggered until it
  leaves *(Claude's call)*. Shouldn't fire while dragging something to the
  edge, or in fullscreen *(Claude's call; tuned after trying)*.

### Commands

```sh
qs -c vesta ipc call overview focus    # toggle the focus view
qs -c vesta ipc call overview grid     # toggle the grid view
qs -c vesta ipc call overview alttab   # Alt+Tab pressed (see above)
```

The shell never edits `~/.config/hypr`. The component doc gives the exact
`hl.bind(...)` lines to paste (SUPER+TAB, ALT+TAB, …), and how to remove
the hyprexpo/Hyprspace/hyprtasking binds and plugins.

### Settings

An **Overview** page in the Settings window *(Claude's call: where)*:
grid mode (Auto / Fixed + columns × rows), Alt+Tab starting scope, and the
four hot-corner actions (a Hot corners section, shown only when `hotcorners`
is installed). Keys live in `settings.json` like the other components'.

### Motion and modes

**Later themed modes may replace the overview's whole look, not just its
motion** (the main design gives each mode its own overview: rooftops,
holograms, cabins). So the logic (which workspaces/windows, selection,
dragging, keys, Hyprland commands) is kept apart from the drawing, so a mode
can swap the drawing later without rewriting the logic. No mode-pack slot
for that is built now *(Claude's call)*.

Everything that moves goes through the mode system (`ModeSurface` /
choreographies, `docs/core.md`), so themed modes can later bring their own
overview and Alt+Tab motion. Normal moves like the prototype: quick,
ease-out zoom (~300 ms, divided by the Motion speed setting). Reduce motion:
views appear and disappear instantly. **Input never waits for animation**:
keys, scrolling and clicks work while zooming; a new scroll retargets an
in-flight slide.

### Previews

Live previews of windows (Quickshell `ScreencopyView` with Hyprland
toplevels, `hyprland-toplevel-export-v1`). If live previews prove too heavy
or windows on hidden workspaces can't be captured, cards fall back to still
frames, then to app icons (as the main design already allows).

## Non-goals (for now)

- **Special workspaces in the overview.** Left for later; the design must
  not block them. The user's plan for later: named scratchpads for regular
  apps (fooyin, koto, ferdium…), one for minimised apps, a general one, and
  maybe **four special workspaces per workspace (top, left, right, bottom)**,
  which would sit naturally around the focus view's middle card.
  (Hot corners *can* toggle a special workspace now; that's just a dispatch.)
- Window actions in the overview beyond going and moving (close, resize,
  float…).
- Workspaces from other monitors, or moving windows between monitors.
- Searching windows by typing.

## Anti-goals

- Alt+Tab flashing a popup on a quick tap.
- Any view that makes you wait for its animation before keys or clicks work.
- Breaking or depending on a particular Hyprland layout.
- A hot corner that fires by accident during normal mouse use.
- One combined view trying to do all three jobs.

## Constraints

- Hyprland (Lua config), Quickshell 0.3.2. Only `qs.core` and
  `qs.services` imports; small files, one job each (main design's rules).
- Per-component guide `docs/components/overview.md` and `hotcorners.md`.
- Testable alone: `./install.sh --components overview` and
  `--components hotcorners`.

## Left to the builder

- Exact sizes, gaps, backdrop (dim vs blur), easing curves (tuned after trying).
- How the focus view's zoom is drawn (e.g. a monitor capture scaled down
  for the opening frame, then live cards).
- How the window list / MRU order is kept (a shared service if both views
  need it).
- Settings key names.

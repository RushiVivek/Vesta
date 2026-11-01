# Overview

Three ways to see your windows: a focus view (one monitor's workspaces in a strip), a grid view, and Alt+Tab. Built so far: the services, the commands and the focus view; the grid and Alt+Tab come in later tasks.

## Commands

```sh
qs -c vesta ipc call overview focus      # open the focus view, or close it
qs -c vesta ipc call overview grid       # open the grid view, or close it
qs -c vesta ipc call overview alttab     # Alt+Tab forwards (not built yet, only logs)
qs -c vesta ipc call overview alttabBack # Alt+Tab backwards (not built yet, only logs)
```

Asking for the other view while one is open switches to it. The overview opens on the monitor that has focus.

## Focus view

`qs -c vesta ipc call overview focus` (bind it to SUPER+TAB, say). The desktop zooms out into a card in the middle of the focused monitor, over the wallpaper dimmed. The workspaces above and below peek in at the top and bottom. The strip is this monitor's workspaces in number order, plus one empty workspace at the end (numbered one past the highest in use on any monitor), so there's always somewhere to drop a window. Special workspaces are left out.

| Key / action | Does |
|---|---|
| ↑ / ↓, k / j, the wheel | select the workspace above / below (one per notch) |
| Enter | go to the selected workspace |
| click a window | go to it and focus it |
| click a card | go to that workspace |
| Esc, or the open command again | close, back where you were |
| Shift+↑ / Shift+↓ | move the selected workspace's most recently used window to the workspace above / below (the selection stays) |
| drag a window onto another card | move it there (Hyprland's layout places it) |
| hold a dragged window near the top or bottom edge | the strip slides along, one workspace per 0.45 s |

It takes the keyboard while open. Keys and clicks work mid-animation, and a new step retargets a slide already moving. Windows on the workspace that's showing are live pictures; the others are the last frame they drew (Hyprland stops drawing hidden windows), or their app icon if they've never been shown.

Card size (56 % of the screen), gap (6 % of its height) and the dim (40 %) are first guesses, to be tuned.

## How a mode hooks in

The view is wrapped in a `ModeSurface` of kind `overview`. Its choreography gets the whole view as `target` and the card being opened from or gone to as `anchorItem` (`docs/core.md`). Normal's is `modes/normal/Zoom.qml`. A mode can bring its own motion through `choreographies.overview`; replacing the cards' look is not a mode slot yet. The logic is kept apart from the drawing: `OverviewControl.qml` holds the selection (by workspace id, so it survives workspaces coming and going), the keys and the Hyprland commands, and `WindowDrag.qml` holds a drag. The grid view reuses both, giving its own list and its own stepping. `FocusView.qml` is only the window, the strip and the wiring; the drawing is in `WorkspaceCard.qml`, `WindowTile.qml` and `Backdrop.qml`.

## Settings

In `~/.config/vesta/settings.json`; anything invalid falls back to its default.

- `overviewGridMode`: `"auto"` (default; the grid fits your windows) or `"fixed"`
- `overviewGridCols`, `overviewGridRows`: the fixed grid, 1-6 by 1-4 (default 3 by 2)
- `altTabScope`: `"all"` (default; every workspace on the monitor) or `"workspace"` (only the current one)
- `hotCorners`: see [`hotcorners.md`](hotcorners.md)

## Services

`Windows` lists every open window (`list`, with `x`/`y` relative to its monitor), keeps them in most-recently-used order (`order`), and can `focus`, `moveTo` a workspace without following, and `goTo` a workspace. `OverviewPanel` holds which view is open and on which monitor.

## Findings from the spikes

These decided how it is built.

## How Alt+Tab catches Alt

Use one bind and let the Alt+Tab window take the keyboard while it is open. No submap.

Paste into your Hyprland Lua. This is the line the component will use; it is not yet tested as written (the spike used its own scratch config and a different IPC target):

```lua
hl.bind("ALT + TAB", hl.dsp.exec_cmd("qs -c vesta ipc call overview alttab"))
```

The window is a 1x1 transparent overlay layer. While Alt+Tab is open it asks for exclusive keyboard focus (`WlrKeyboardFocus.Exclusive`) and watches for Alt being released. When it closes, focus goes back to the window you were on.

What was measured (Alt+Tab simulated with a virtual keyboard, 20 presses each):

- Alt held 90 ms or longer: Alt release seen every time, and the previous window kept focus. 20 out of 20 at about 110 ms and at 0.5 s, plus 80 more presses at about 90, 120, 160 ms and 0.5 s with no misses. Between about 60 and 90 ms was not measured.
- Pressing Tab again while Alt is held reaches the Hyprland bind (20 out of 20), not the window, so the bind can step the selection.
- A very fast flick, Alt down for about 60 ms, missed the release 19 times out of 20: Alt is already up before the window has focus, so it never sees the release. The window then stays open until you press any key. The fix to build in: the window treats any key press that arrives without Alt held as "Alt was released" and closes. That was tested and works. A quick tap never shows the popup anyway (it waits 150 ms), so after a very fast flick a missed release only means the next key press finishes the switch. That rule is built in Task 6.

The submap fallback (a release bind on `Alt_L`) does not work and is not needed. Hyprland does not fire a release bind for Alt once another key (Tab) was pressed while Alt was held. This was tried with `ALT_L`, `Alt_L`, `code:64`, `ignore_mods` and a catchall, in and out of a submap.

## Previews

Live window pictures come from `ScreencopyView { captureSource: toplevel.wayland }`, and they work for windows on other workspaces, but a hidden window is a still, not live.

- A window on the visible workspace is live and updates.
- A window on a hidden workspace shows a real picture, but it is the last frame it drew before it was hidden. A clock in a hidden terminal stayed frozen at the moment it was hidden, most likely because Hyprland stops asking hidden windows to draw (not verified). Do not promise motion for other workspaces.
- A window that was never shown (opened silently on a hidden workspace) has no picture, so show an icon for it.
- `live: false` gives one still frame for every window, hidden ones included, and costs nothing while it is open.
- Create the preview views when the overview opens, not before. Views that were already open when their window got hidden went blank until they were recreated.
- Cost with 8 live views: about 10% of one core for the shell and about 8% for Hyprland. With `live: false` both stay near 0%. Use live only for the visible workspace and still for the rest.

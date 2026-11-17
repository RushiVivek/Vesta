# Overview

Three ways to see your windows: a focus view (one monitor's workspaces in a strip), a grid view, and Alt+Tab.

## Commands

```sh
qs -c vesta ipc call overview focus      # open the focus view, or close it
qs -c vesta ipc call overview grid       # open the grid view, or close it
qs -c vesta ipc call overview alttab     # Alt+Tab: open the switcher, or step forwards
qs -c vesta ipc call overview alttabBack # Shift+Alt+Tab: open it, or step backwards
```

Asking for the other view while one is open switches to it. The overview opens on the monitor that has focus.

## Binds

Paste into your Hyprland Lua (the keys are your choice; these are the suggestions):

```lua
hl.bind("SUPER + TAB", hl.dsp.exec_cmd("qs -c vesta ipc call overview focus"))
hl.bind("SUPER + SHIFT + TAB", hl.dsp.exec_cmd("qs -c vesta ipc call overview grid"))
hl.bind("ALT + TAB", hl.dsp.exec_cmd("qs -c vesta ipc call overview alttab"))
hl.bind("SHIFT + ALT + TAB", hl.dsp.exec_cmd("qs -c vesta ipc call overview alttabBack"))
```

### Old overview plugins

On Hyprland 0.57 hyprexpo, Hyprspace and hyprtasking no longer load, so they can go. Remove their `require` lines and bind files from your config, and run `hyprpm remove <plugin>` for any you installed with hyprpm. Make sure SUPER+TAB is not still bound to hyprexpo, or it will clash with the bind above.

## Focus view

Bound to SUPER+TAB above. The desktop zooms out into a card in the middle of the focused monitor, over the wallpaper dimmed. The workspaces above and below peek in at the top and bottom. The strip is this monitor's workspaces in number order, plus one empty workspace at the end (numbered one past the highest in use on any monitor), so there's always somewhere to drop a window. Special workspaces are left out.

| Key / action | Does |
|---|---|
| ↑ / ↓, k / j, the wheel | select the workspace above / below (one per notch) |
| ← / →, h / l | pick the window to the left / right in the selected workspace (stops at the ends) |
| Tab / Shift+Tab | pick the next / previous window (wraps) |
| move the mouse over a window | pick it (on the selected workspace) |
| Enter | go to the picked window and focus it; on an empty workspace, go there |
| click a window | go to it and focus it |
| click a card | go to that workspace |
| Esc, or the open command again | close, back where you were |
| Shift+↑ / Shift+↓ | move the picked window to the workspace above / below; the selection follows it (the strip slides it to the middle) and it stays picked |
| drag a window onto another card | move it there (Hyprland's layout places it) |
| hold a dragged window near the top or bottom edge | the strip slides along, one workspace per 0.45 s |
| Alt+↓ / Alt+↑ | make a new workspace right after / right before the selected one, with the picked window in it; the selection follows it and it stays picked |
| drag a window into the gap between two cards | a bar shows there; drop to make a new workspace there with the window in it |

**New workspaces in between.** Workspaces are numbers, so making one between 3 and 4 renumbers: the new one becomes 4, the old 4 becomes 5, and so on up to the first free number (only as far as needed: if 5 was free, only 4 moves). Your SUPER+number keys follow the new numbers. The workspace you're on keeps its windows and stays on screen, under its new number. Workspaces on another monitor are never renumbered: if making room would need that, nothing happens.

The **picked window** has a ring in the accent colour. It is the window the keys act on. When a workspace is selected, its most recently used window is picked. Stepping goes in the order you see: left to right, then top to bottom. If the picked window closes, the one next to it is picked. Moving to the empty workspace at the end works too: it becomes a real one, the selection lands on it, and a new empty one appears after it.

It takes the keyboard while open. Keys and clicks work mid-animation, and a new step retargets a slide already moving. Windows on the workspace that's showing are live pictures. Those on other workspaces are refreshed 10 times a second, and while the view is open Hyprland asks them to keep drawing; browsers and GTK apps do, kitty and Qt apps stay the last frame they drew (see Previews). A window that has never been shown shows its app icon until it draws. A window you move keeps its picture in its new card, and once Hyprland has laid out the two workspaces again (about 0.25 s, and again at 0.9 s) every window on both takes its picture again, so the one left behind shows its new size.

Card size (56 % of the screen), gap (6 % of its height) and the dim (40 %) are first guesses, to be tuned.

In Spider-Man mode the focus view is a city skyline instead: the same view with the workspaces as buildings side by side, so the keys turn sideways (←/→ and the wheel select, Shift+←/→ move, Alt+←/→ insert, ↑/↓ do nothing). See `docs/modes/spiderman.md`.

## Grid view

Bound to SUPER+SHIFT+TAB above (your pick). The same zoom as the focus view, but this monitor's workspaces are laid out as a grid of cards, each the shape of the screen, centred, with a small gap (2 % of the screen). Special workspaces are left out.

Two modes, set in Settings (see below):

- Auto (default): the occupied workspaces on this monitor, the one you're on, and one empty one at the end. The grid is 2 by 2 for up to 4, 3 by 2 for 5 or 6, 3 by 3 for up to 9, then 3 wide and as many rows as needed. It follows workspaces coming and going.
- Fixed: workspaces 1 to cols times rows, empty ones included. A workspace that lives on another monitor is skipped.

| Key / action | Does |
|---|---|
| arrows, h j k l | move the selection (stops at an edge or an empty cell) |
| Tab / Shift+Tab | pick the next / previous window in the selected card (wraps) |
| move the mouse over a window | select its card and pick it |
| Enter | go to the picked window and focus it; on an empty card, go there |
| click a card | go to that workspace |
| click a window | go to it and focus it |
| Esc, or the open command again | close, back where you were |
| Shift + arrows | move the picked window to the neighbouring card (nothing at an edge); the selection follows it and it stays picked |
| drag a window onto another card | move it there |

The picked window works as in the focus view: a ring, the most recently used one by default, stepping left to right then top to bottom.

The keyboard is taken while open; opening the other view switches to it. The selection, keys and Hyprland commands are the same `OverviewControl.qml` the focus view uses, with a 2-D stepping (`gridStep`). `OverviewGrid.qml` is the window, the grid and the wiring. It can't be called `GridView`: that name is a QtQuick type and would win.

## Alt+Tab

Bound to ALT+TAB and SHIFT+ALT+TAB above. A quick tap goes straight back to the window you were on before, and nothing is drawn. Hold Alt and after 150 ms a row of this monitor's windows appears, most recently used first, each with its picture, app icon and title; the previous window is picked.

| Key, with Alt held | Does |
|---|---|
| Tab / Shift+Tab | pick the next / previous window (wraps) |
| ` (backtick) | flip between every window on this monitor and only this workspace's |
| Esc | close, stay where you were |
| let go of Alt | go to the picked window (and its workspace) |
| click a window | go to it |

Shift+Alt+Tab from closed starts on the least recently used window. With "All workspaces", windows in special workspaces (minimised, the scratchpad, background apps, any of your own) are offered too, from every monitor, with a small badge naming the special workspace. They come after the other windows, so a quick tap never pulls one up, except those of a special workspace showing on this monitor right now. Picking one brings its special workspace up on this monitor and focuses the window; it stays in the special workspace. "This workspace" leaves them out. The scope it starts in is the `altTabScope` setting; the backtick only changes it until it closes. Alt+Tab does nothing while the focus view or the grid is open.

How it catches Alt (see the findings below): the bind opens a see-through window that takes the keyboard and waits for Alt to be released; the popup is drawn only if Alt is still held when 150 ms are up.

Windows on the workspace showing are live pictures; the others are refreshed 10 times a second while the popup shows (browsers and GTK apps keep moving, see Previews); one never shown is its app icon. The pictures are made when the popup appears. The recently used order comes from Hyprland's focus events, and from its focus history when the shell starts.

`AltTabControl.qml` holds what it does: the list, the pick, the keys and the switch (the re-pick when windows close is `prunePick` in `overview.js`). `AltTab.qml` is only the window, the 150 ms delay and the drawing, and `SwitcherItem.qml` draws one window in the row (reusing `WindowTile.qml` for the picture), so a mode could redraw it without touching the logic.

### Known limits

- A very fast flick (Alt down for roughly under 70 ms) can let go of Alt before Alt+Tab has the keyboard, and Vesta can't read whether Alt is still held. The popup then stays up until your next key: Esc closes it without switching, any other key finishes the switch (and is used up).
- While Alt+Tab holds the keyboard, Hyprland has no active window. If your config dims inactive windows (for example `decoration.inactive_opacity`, your own choice), the window you're leaving can dim for a moment on each tap.

## Layouts

Tried with dwindle, master, scrolling and monocle (Hyprland 0.57's four), in the focus view, the grid and Alt+Tab, with keys, Shift moves and drags:

- Dwindle and master: the cards match the screen.
- Scrolling: a card shows every column side by side as one strip, the ones off the screen to the left and right too, scaled to fit the card (niri-style); ←/→ walk the columns. A column that has never been on screen has no picture yet and shows its app icon.
- Monocle: every window has the same place, so the card shows the one Hyprland is showing, with the others under it in recently used order. The picked window is drawn on top, so stepping with Tab or ←/→ shows each one in turn. Move the shown window away and the card shows the one Hyprland shows next.
- Floating windows are drawn where they are; one hanging off the screen is cut at the card's edge.

## How a mode hooks in

The view is wrapped in a `ModeSurface` of kind `overview`. Its choreography gets the whole view as `target` and the card being opened from or gone to as `anchorItem` (`docs/core.md`). Normal's is `modes/normal/Zoom.qml`. A mode can bring its own motion through `choreographies.overview`, and its own focus-view layout through `overviewView` (below). The logic is kept apart from the drawing: `OverviewControl.qml` holds the selection (by workspace id, so it survives workspaces coming and going), the picked window (by address; the order and the re-pick are `byPosition`, `stackRank`, `stepPick` and `keepPick` in `overview.js`), the keys and the Hyprland commands (including the insert, `insertAt`), and `WindowDrag.qml` holds a drag (and a drop in a gap, which the focus view's `gapAt` names). The grid view reuses both, giving its own list and its own stepping. `WindowStills.qml` keeps the picture of a window being moved. `FocusView.qml` and `OverviewGrid.qml` are only the window and the wiring (the grid also its cards; the focus view's are in its layout); the drawing is in `WorkspaceCard.qml`, `WindowTile.qml` (which also draws the ring) and `Backdrop.qml`.

### A mode's own focus view

`ModeDef.overviewView` is a `Component` that places and draws the focus view's workspaces instead of the strip (`Strip.qml`, the default). `FocusView.qml` keeps everything else: the window, keys, the workspace list and its `cards` model, pictures, drag, wheel and the zoom. The layout fills the window and keeps Strip's contract:

- In (set by FocusView): `control` (OverviewControl), `drag` (WindowDrag), `pictures` (WindowStills), `cards` (a ListModel of `{ wid }`), `wallpaper`, `slide` (animate slides), `showing`.
- Out: `axis` (`"vertical"` or `"horizontal"`), `layoutKey` (changes whenever content moves under a still pointer), `cardItem(id)`, `tileItem(address)`, `cardAt(pos)`, `gapAt(pos)`, positions in window coordinates.
- It owns the card `Repeater` and wires each `WorkspaceCard`'s signals to `control`, `drag` and `pictures` as Strip does.

The axis turns the keys: on a vertical layout ↑/↓ and the wheel step workspaces, ←/→ pick a window, Alt+↑/↓ insert, and a drag held at the top or bottom edge slides; on a horizontal one it is ←/→, the wheel, Alt+←/→ and the left and right edges, and ↑/↓ do nothing (Tab still picks). `OverviewControl.insertDirs` names the arrows that insert.

## Settings

In `~/.config/vesta/settings.json`; anything invalid falls back to its default.

- `overviewGridMode`: `"auto"` (default; the grid fits your windows) or `"fixed"`
- `overviewGridCols`, `overviewGridRows`: the fixed grid, 1-6 by 1-4 (default 3 by 2)
- `altTabScope`: where Alt+Tab starts: `"all"` (default; every window on this monitor) or `"workspace"` (only the current workspace's)
- `hotCorners`: see [`hotcorners.md`](hotcorners.md)

## Services

`Windows` lists every open window (`list`, with `x`/`y` relative to its monitor), keeps them in most-recently-used order (`order`, filled from Hyprland's focus history at start, then from focus events), and can `focus`, `moveTo` a workspace without following, `insert` a new workspace (the renumbering plan is `insertPlan` in `overview.js`), and `goTo` a workspace; after a move it bumps `recaptures` for the two workspaces so their pictures are taken again. `LiveHidden` keeps off-screen windows drawing while a view is open. `OverviewPanel` holds which view is open and on which monitor.

## Findings from the spikes

These decided how it is built.

### How Alt+Tab catches Alt

Use one bind and let the Alt+Tab window take the keyboard while it is open. No submap.

Both lines are in the Binds section above, and work as written (tested through the finished component).

In the spike the window was a 1x1 transparent overlay layer; the built one covers the screen, see-through and letting clicks through until the popup shows. While Alt+Tab is open it asks for exclusive keyboard focus (`WlrKeyboardFocus.Exclusive`) and watches for Alt being released. When it closes, focus goes back to the window you were on.

What was measured (Alt+Tab simulated with a virtual keyboard, 20 presses each):

- Alt held 90 ms or longer: Alt release seen every time, and the previous window kept focus. 20 out of 20 at about 110 ms and at 0.5 s, plus 80 more presses at about 90, 120, 160 ms and 0.5 s with no misses. Between about 60 and 90 ms was not measured.
- Pressing Tab again while Alt is held reaches the Hyprland bind (20 out of 20), not the window, so the bind can step the selection.
- A very fast flick, Alt down for about 60 ms, missed the release 19 times out of 20: Alt is already up before the window has focus, so it never sees the release. The window then stays open until you press any key. The fix to build in: the window treats any key press that arrives without Alt held as "Alt was released" and closes (Esc closes without switching). That was tested and works. That rule is built in. Measured on the build: Alt held about 70, 90 and 160 ms was seen 10, 10 and 20 times out of as many; about 50 ms was missed 9 times out of 10.

The submap fallback (a release bind on `Alt_L`) does not work and is not needed. Hyprland does not fire a release bind for Alt once another key (Tab) was pressed while Alt was held. This was tried with `ALT_L`, `Alt_L`, `code:64`, `ignore_mods` and a catchall, in and out of a submap.

### Previews

Live window pictures come from `ScreencopyView { captureSource: toplevel.wayland }`, and they work for windows on other workspaces, but a hidden window is a still, not live.

- A window on the visible workspace is live and updates.
- A window on a hidden workspace shows a real picture, but it is the last frame it drew before it was hidden. A clock in a hidden terminal stayed frozen at the moment it was hidden, most likely because Hyprland stops asking hidden windows to draw (not verified). Do not promise motion for other workspaces.
- A window that was never shown (opened silently on a hidden workspace) has no picture, so show an icon for it.
- `live: false` gives one still frame for every window, hidden ones included, and costs nothing while it is open.
- Create the preview views when the overview opens, not before. Views that were already open when their window got hidden went blank until they were recreated.
- Cost with 8 live views (first spike): about 10% of one core for the shell and about 8% for Hyprland. With `live: false` both stay near 0%.
- A moved window lost its picture: its tile is made again in the new card, and the new picture never got a frame. The same happened to a window on the showing workspace when its neighbour moved away and it was resized. Fixed two ways: the old tile's picture is taken (`grabToImage`) just before the move (Shift+arrows) or when a drag starts, and shown in the new tile; and a picture with no frame starts its capture again every 0.3 s, up to 6 times. Tried live: the real last frame comes back on the first retry, for the moved window and the resized one.
- Live pictures of other workspaces: Hyprland stops asking a hidden window to draw. Its `render_unfocused` window rule keeps asking it (`misc:render_unfocused_fps` times a second, 15 by default). Setting it with `set_prop` (tried first) only takes effect once something else makes Hyprland re-check that window's rules, which is why it seemed to do nothing. So while a view or the Alt+Tab popup is open, Vesta tags this monitor's windows (`vesta-live`; Hyprland skips the ones it is drawing anyway, and this also covers windows a monocle layout hides and scrolling columns off screen) and a window rule named `vesta-live-hidden` turns `render_unfocused` on for that tag; it also sets the fps option to 15, and on close it takes the tags off and puts the option back as it was. If the shell stops while one is open, the next start takes the tags off and restores the option.
- What it does per app, measured with a clock in each (frames drawn while hidden, on a workspace you had been on and left; before → with the rule): Firefox 0 → 25 a second, a GTK app (zenity) 0 → 15: they move. kitty 0 → 0, a Qt app 0 → 0: they stay the last frame. The reason: when you leave a workspace, Hyprland tells its windows they are suspended (always; no option or window property turns that off), and kitty and Qt stop drawing while suspended, whatever else Hyprland asks. Windows opened straight onto a hidden workspace and never shown aren't suspended, and all four draw with the rule (kitty 2 → 12, Qt 0 → 10 a second). mpv keeps drawing while hidden either way. Okular wasn't tried (it was in use); it is a Qt app.
- A live picture of a hidden window doesn't move even when the window draws: a live capture waits for Hyprland to report the window changed, and it doesn't for hidden ones. So hidden windows are fresh stills taken 10 times a second instead (`poll` on `WindowTile`), and only windows on screen are live.
- Cost, grid open with 12 windows (two animating on a hidden workspace), one core: before this (live only on the workspace showing, no rule) Hyprland 10.7 % and the shell 11.9 %; with the rule and the 10-a-second stills, 11.2 % and 12.6 %; 5 a second, 10.8 % and 12.3 %. With nothing open both are near 0.
- One limit, from Hyprland: once a window is in its "keep drawing" list, taking the rule off doesn't take it out; Hyprland only clears that list when one of the windows in it closes. Until then those windows go on being asked to draw 15 times a second while hidden. An idle window draws nothing, so this costs only for windows that animate and don't stop when suspended (a browser tab with an animation).

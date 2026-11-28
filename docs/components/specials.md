# Special workspaces

Hyprland special workspaces for things you want open but out of the way. Each one slides in over your workspace and away again.

- **Background apps**: apps that should stay running without taking up a workspace (a music player, a chat app). Each one lives in its own special workspace, `special:<name>`.
- **Minimised**: `special:minimized`, for windows you're done with for now.
- **Scratchpad**: `special:scratchpad`, for a terminal kept handy or a long command you check on now and then. Nothing is started there for you, and whatever you open there stays.

## Keys

Vesta sets nothing for its special workspaces beyond their names (`special:minimized`, `special:scratchpad`, `special:<app name>`), so their defaults (layout, gaps, borders…) are ordinary `hl.workspace_rule`s in your config, e.g. in `~/.config/hypr/vesta/specials.lua`. A background app added in Settings → Specials needs its own rule there to get anything but `general:layout`.

Vesta never edits your Hyprland config, so the binds are yours to add, e.g. in `~/.config/hypr/vesta/specials.lua` (these are the suggested keys):

```lua
-- Special workspaces (Vesta)
hl.bind("SUPER + Z", hl.dsp.exec_cmd("qs -c vesta ipc call specials menu"))
hl.bind("SUPER + S", hl.dsp.exec_cmd("qs -c vesta ipc call specials scratchpad"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("qs -c vesta ipc call specials toScratchpad"))
hl.bind("SUPER + H", hl.dsp.exec_cmd("qs -c vesta ipc call specials minimise"))
hl.bind("SUPER + SHIFT + H", hl.dsp.exec_cmd("qs -c vesta ipc call specials minimized"))
hl.bind("SUPER + ALT + TAB", hl.dsp.exec_cmd("qs -c vesta ipc call specials layouts"))
hl.bind("SUPER + ALT + SHIFT + TAB", hl.dsp.exec_cmd("qs -c vesta ipc call specials layoutsBack"))
```

- **SUPER+Z** opens the background-apps menu (below). If a background app is showing on your screen, it hides that instead; with the menu open, it closes it.
- **SUPER+S** shows or hides the scratchpad, even when it's empty.
- **SUPER+Shift+S** sends the focused window into the scratchpad without following it. On a window inside the open scratchpad, it puts the window back on the regular workspace underneath, and closes the scratchpad.
- **SUPER+H** minimises the focused window: it moves to `special:minimized` without following it. On a window inside the open minimised workspace, it puts the window back on the regular workspace underneath, and closes minimised. On an empty workspace it does nothing.
- **SUPER+Shift+H** shows or hides the minimised windows.
- **SUPER+Alt+Tab** opens the layout picker (below).

A blur behind special workspaces is Hyprland's own setting, off by default. To have it, add this to your config:

```lua
hl.config({ decoration = { blur = { special = true } } })
```

## Background apps

`specialApps` in `~/.config/vesta/settings.json` is the list: `[{ "name": "music", "command": "fooyin", "class": "fooyin" }]`.

- `name`: the special workspace's name (`special:music`). Letters, digits, `-` and `_` only; it must be unique, and `minimized` and `scratchpad` are taken.
- `command` (optional): what starts the app, run with `sh -c`. Without one, nothing is started: picking the app just shows its special workspace, and a window of its class is still moved there however you open it.
- `class`: the app's window class (`hyprctl clients` shows it), compared ignoring case; two apps can't share one. The command alone can't tell which window is the app's (`koto serve` opens none of its own).

Entries with a bad name or an empty class are skipped.

A window whose class matches an entry is moved into that entry's special workspace, however it was started: your autostart, the launcher, a terminal. When the shell starts, it also sweeps windows that are already open. Moving it onto a regular workspace gets it pulled back. One you put in another special workspace (minimised, the scratchpad, one of your own) stays there.

## The menu

SUPER+Z opens a small card in the middle of the focused screen listing the background apps, numbered, with a dot on the ones running. Up/Down (or Tab) move, Enter or a click picks, 1-9 pick straight away, Esc or a click outside closes. Picking an app:

- not running: starts it and shows its special workspace (the window lands there when it appears);
- running in its special workspace: shows it, or hides it if it's the one already showing;
- running but minimised: pulls it back into its special workspace and shows that.

The menu and the layout picker close any other Vesta panel that's open (the launcher, quick settings, Settings, Alt+Tab, the overview…) and take the keyboard once it has gone; opening one of those, or Alt+Tab, closes them in turn.

With no apps set up, the card says so and opens Settings on a click or Enter. The launcher has the same thing as "Show <name>" rows.

## Layout picker

Hold SUPER+Alt and tap Tab: a strip with Hyprland's four layouts (Dwindle, Master, Scrolling, Monocle) shows in the middle of the focused screen, the next one picked. Tab steps on, Shift+Tab back; letting go of SUPER or Alt applies the picked layout to the workspace you're on (a special workspace if one is showing on that screen). To back out, press Esc while still holding SUPER+Alt, then let go: Esc closes it and the layout stays as it was. Once the strip shows you can also click a layout to apply it, or click anywhere else to close it. A quick tap moves to the next layout without anything showing. SUPER+Alt+Shift+Tab starts backwards.

The layout is a runtime Hyprland rule (`hl.workspace_rule`). It stays through mode switches, Hyprland reloads and shell restarts (`services/WorkspaceLayouts.qml` puts it back after each reload, whoever started it, and when Vesta starts, and keeps it in `~/.cache/vesta/layouts.json` for this Hyprland session). Once the workspace has had windows and you close or move away the last one, it goes back to the layout it had before your first pick, the one from your Hyprland config. Picking that layout yourself forgets the pick too. Logging in again starts with none.

## Install

`./install.sh --components specials` works on its own.

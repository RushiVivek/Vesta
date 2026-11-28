| `specials layouts` | Opens the layout picker, or steps on | SUPER+Alt+Tab |
| `specials layoutsBack` | Opens it, or steps back | SUPER+Alt+Shift+Tab |
| `specials menu` | Opens / closes the background-apps menu; hides a background app showing on the focused screen instead | SUPER+Z |
# IPC commands

Every Vesta command you can bind to a key or run in a terminal, in one place.
Each component's own guide in [`components/`](components/) has the details.

```sh
qs -c vesta ipc show                          # what the running shell offers (always current)
qs -c vesta ipc call <target> <command> [arg]
```

Running from the repo instead of an install: `qs -p <repo> ipc …`. A target
exists only when its component is installed (`mode` always does).

## Binding a command to a key

Vesta never edits your Hyprland config. Keeping everything Vesta needs in one
folder makes it easy to find and to drop: `~/.config/hypr/vesta/`, with an
`init.lua` that requires each file (`autostart`, `binds`, `panels`,
`specials`) and `require("vesta")` at the end of `hyprland.lua`. Add the
lines you want there (for example `~/.config/hypr/vesta/panels.lua`):

```lua
hl.bind("SUPER + A", hl.dsp.exec_cmd("qs -c vesta ipc call phone toggle"))
```

To try a bind for this session only, without touching the file:

```sh
hyprctl eval 'hl.bind("SUPER + A", hl.dsp.exec_cmd("qs -c vesta ipc call phone toggle"))'
```

`hyprctl binds` lists such binds only as `exec_cmd` and a number, not the
command, so look for the key before adding a second one.
`hyprctl eval 'hl.unbind("SUPER + A")'` removes it.

Suggested keys are the ones each guide uses; any free key works.

## Launcher — [guide](components/launcher.md)

| Command | What it does | Suggested key |
|---|---|---|
| `launcher spotlight` | Opens the spotlight search, or closes it; from the app grid, switches to it | SUPER+Space |
| `launcher grid` | Opens the full-screen app grid, or closes it; from spotlight, switches | SUPER+Return |
| `launcher close` | Closes either | |

## Overview and Alt+Tab — [guide](components/overview.md)

| Command | What it does | Suggested key |
|---|---|---|
| `overview focus` | Opens the focus view (this workspace's windows), or closes it | SUPER+Tab |
| `overview grid` | Opens the grid of every workspace, or closes it | SUPER+Shift+Tab |
| `overview alttab` | Opens the window switcher, or steps forwards | Alt+Tab |
| `overview alttabBack` | Opens it, or steps backwards | Shift+Alt+Tab |

## Special workspaces — [guide](components/specials.md)

| Command | What it does | Suggested key |
|---|---|---|
| `specials scratchpad` | Shows / hides the scratchpad | SUPER+S |
| `specials toScratchpad` | Sends the focused window into the scratchpad, or puts it back from it | SUPER+Shift+S |
| `specials minimise` | Minimises the focused window, or puts it back from minimised | SUPER+H |
| `specials minimized` | Shows / hides the minimised windows | SUPER+Shift+H |

## Phone — [guide](components/phone.md)

| Command | What it does | Suggested key |
|---|---|---|
| `phone toggle` | Opens / closes it. Pinned: gives it the keyboard, or gives it back | SUPER+A |
| `phone pin` | Pins it to the right edge, or unpins and closes it | SUPER+Shift+A |
| `phone open <app>` | Opens straight into an app: `home`, `music`, `clock`, `calendar`, `weather`, `notes`, `gallery`, `camera`, `clipboard`, `calculator`, `kdeconnect` | SUPER+V (`clipboard`) |
| `phone close` | Closes it. Pinned: gives the keyboard back | |
| `phone timer <seconds>` | Starts the Clock's timer | |
| `phone stopRinging` | Stops every alarm and timer that's ringing | |
| `phone screenshot <mode>` | A screenshot: `screen`, `region` or `window` | |
| `phone record` | Starts recording the screen, or stops the recording | |
| `phone state` / `clock` / `calendar` | Print what it's doing, the clock's alarms and timers, the calendar's events (for checking) | |

## Quick settings — [guide](components/quicksettings.md)

| Command | What it does | Suggested key |
|---|---|---|
| `quicksettings toggle` | Opens / closes the quick settings panel | SUPER+, |
| `quicksettings open` / `close` | Opens / closes it | |

## Settings — [guide](components/settings.md)

| Command | What it does | Suggested key |
|---|---|---|
| `settings toggle` | Opens / closes the Settings window | SUPER+Shift+, |
| `settings open <page>` | Opens it on a page: `look`, `bar`, `notifications`, `overview`, `specials`, `displays`, `audio`, `power`, `nightlight`, `keyboard`, `phone` (an unknown page opens Look) | |
| `settings close` | Closes it | |

## Wallpaper — [guide](components/wallpaper.md)

| Command | What it does | Suggested key |
|---|---|---|
| `wallpaper toggle` | Opens / closes the wallpaper picker | SUPER+W |
| `wallpaper random` | Sets a random wallpaper from the active folder | |
| `wallpaper set <path or name>` | Sets that wallpaper (a name is looked up in the active folder) | |
| `wallpaper current` | Prints the wallpaper in use | |
| `wallpaper settings` | Opens the picker's own settings | |

## System monitor — [guide](components/sysmon.md)

| Command | What it does | Suggested key |
|---|---|---|
| `sysmon toggle` | Opens / closes the system monitor | Ctrl+Shift+Escape |
| `sysmon open` / `close` | Opens / closes it | |

## Power screen — [guide](components/power.md)

| Command | What it does | Suggested key |
|---|---|---|
| `power toggle` | Opens / closes the power screen (lock, suspend, shut down…) | SUPER+X |
| `power open` / `close` | Opens / closes it | |

## Notifications — [guide](components/notifications.md)

| Command | What it does | Suggested key |
|---|---|---|
| `notifications toggleHistory` | Opens / closes the notification history | |
| `notifications toggleDnd` | Turns Do not disturb on / off | |
| `notifications dismissLatest` | Dismisses the newest popup | |
| `notifications invokeLatest` | Acts on the newest one, like clicking it | |
| `notifications clearHistory` | Clears the history | |

## On-screen display — [guide](components/osd.md)

These change the setting and show the popup. Bind them to the keys
themselves (with `hl.bind`'s repeat / locked flags if you want them to work
held down or on the lock screen).

| Command | What it does | Key |
|---|---|---|
| `osd volumeUp` / `volumeDown` | Volume ±5 % | XF86AudioRaiseVolume / XF86AudioLowerVolume |
| `osd volumeMute` | Mutes / unmutes the speakers | XF86AudioMute |
| `osd micMute` | Mutes / unmutes the mic | XF86AudioMicMute |
| `osd brightnessUp` / `brightnessDown` | Brightness ±5 % (never fully off) | XF86MonBrightnessUp / XF86MonBrightnessDown |
| `osd playPause` / `next` / `previous` / `stop` | Controls the player Vesta shows | XF86AudioPlay / XF86AudioNext / XF86AudioPrev / XF86AudioStop |
| `osd capsLock` / `numLock` | Shows the new Caps / Num Lock state | CAPS + Caps_Lock / MOD2 + Num_Lock, with `release = true` (the lock counts as held when its key is pressed or released, so a bind without that modifier never fires; it only turns off on key-up, so a key-down bind shows the old state) |

## Modes — [core](core.md)

| Command | What it does |
|---|---|
| `mode list` | Prints the installed modes |
| `mode get` | Prints the active mode |
| `mode set <name>` | Switches mode; prints the active mode (unchanged if refused) |

## Visitor — [guide](components/visitor.md)

| Command | What it does |
|---|---|
| `visitor visit` | The mode's figure drops in now on the focused monitor (skips only the dice; every other rule holds) |

# Phone

A phone on your desktop: a home screen with apps that each open inside it.
It comes up in the middle of the screen, or it can be pinned to the right
edge and stay there while you work. Every mode can dress it and give it its
own entrance (kind `phone`; Normal lifts it up from below). The entrance is
told why the middle phone comes or goes (`PhonePanel.centreReason`): "dock"
when it's pinned or unpinned, "shot" when a screenshot or recording wants it
gone at once.

Install: `./install.sh --components phone` (with any others you want).
Needs `ffmpeg` (for `ffprobe`), `curl`, `zenity`, `libnotify` (`notify-send`),
`pipewire-audio` (`pw-play`), `sound-theme-freedesktop`, `inotify-tools`,
`cliphist`, `wl-clipboard`, `wl-clip-persist`, `grim`, `slurp` and
`gpu-screen-recorder`; KDE Connect is optional.

## Opening it

Add the bind to your Hyprland config (the installer never edits it):

```lua
hl.bind("SUPER + A", hl.dsp.exec_cmd("qs -c vesta ipc call phone toggle"))
hl.bind("SUPER + SHIFT + A", hl.dsp.exec_cmd("qs -c vesta ipc call phone pin"))
hl.bind("SUPER + V", hl.dsp.exec_cmd("qs -c vesta ipc call phone open clipboard"))
-- optional
hl.bind("Print", hl.dsp.exec_cmd("qs -c vesta ipc call phone screenshot region"))
```

| Command | What it does |
|---|---|
| `qs -c vesta ipc call phone toggle` | Opens / closes it (pinned: gives it the keyboard, or gives it back) |
| `qs -c vesta ipc call phone open music` | Opens straight into an app: `home`, `music`, `clock`, `calendar`, `weather`, `notes`, `gallery`, `camera`, `clipboard`, `calculator`, `kdeconnect` |
| `qs -c vesta ipc call phone close` | Closes it (pinned: gives the keyboard back) |
| `qs -c vesta ipc call phone pin` | Pins it to the side, or unpins and closes it |
| `qs -c vesta ipc call phone timer 300` | Starts a 5-minute timer |
| `qs -c vesta ipc call phone stopRinging` | Stops every alarm and timer that's ringing |
| `qs -c vesta ipc call phone screenshot region` | A screenshot: `screen`, `region` or `window` |
| `qs -c vesta ipc call phone record` | Starts recording the screen, or stops the recording |
| `qs -c vesta ipc call phone state` | Prints what it's doing (for checking; `clock` and `calendar` print those) |

Also: a click on the bar's clock toggles it, and a click on the bar's
media chip opens Music (a middle click there plays / pauses).

## The phone

A dark bezel around a rounded screen, with a status bar on top (time,
network, battery; just for looking) and a navigation bar at the bottom:
back (like Esc), home, pin / unpin, and while pinned, put away (like
Shift+Esc). Pinned, the bezel glows in the accent colour while the phone
has the keyboard, so you can see where your typing goes. (The case is the
mode's `device` frame: a themed mode may draw it its own way, like
Spider-Man's red case with a yellow edge.)

## In the middle, or pinned

- **In the middle**: the desktop dims behind it and it has the keyboard. Esc
  goes back to the home screen, then closes; a click outside closes.
- **Pinned** (the pin button, or SUPER+SHIFT+A): it sits on the right edge
  and windows shrink to make room. It never takes the keyboard by itself.
  SUPER+A (or a click on it, or `open <app>`) gives it the keyboard; Esc on
  the home screen, SUPER+A again or a click into a window gives it back to
  the window you were in. Unpinning with the pin button floats it into the
  middle; SUPER+SHIFT+A unpins and closes it.
- **Put away** (Shift+Esc, or the › button): it
  disappears and windows get the space back, but it stays pinned; the next
  SUPER+A brings it back.
- Pinned, put away and the monitor are remembered across restarts
  (`~/.local/state/vesta/phone.json`). If that monitor isn't connected, it
  docks on the focused one.

## Home screen

At the top, the time and date, the weather (once a city is set) and what's
playing (only while something plays; a click opens Music); the apps sit at
the bottom. The background is the desktop's wallpaper, or the phone's own:
set it in Settings → Phone, or press **Shift+Enter** on a wallpaper in the
wallpaper picker. Each mode keeps its own phone wallpaper (one set in
Spider-Man mode stays there), and whether it's darkened behind the icons is a
per-mode switch in Settings → Phone too (`phoneWallpapers`, `phoneDims`;
`phoneWallpaper` is Normal's from before).

With the phone holding the keyboard, **1**–**9** open the apps in order and
**0** the tenth; each icon shows its number.

A mode dresses the home screen, the bars and the apps' controls through its
frames (the time's `caption`, the apps' `tile`, `badge` and `tag`, the
`strip`s and `key`s; see `docs/core.md`); Spider-Man makes it a comic page.

## Apps

While the phone has the keyboard, a line above the navigation bar lists the
open app's keys. The gear in the navigation bar opens Settings → Phone.

### Music

- **Now playing**: cover, title, artist — album, a progress bar you can
  drag to seek (when the player allows it), and the controls. Shuffle and
  repeat show only when the player supports them. The background is the
  blurred cover.
- **Lyrics**: the line being sung is large and kept in the middle; tap a
  line to jump there. Plain (untimed) lyrics just scroll. A small header has
  the song and ⏮ ⏯ ⏭. Scroll the lyrics yourself and they stay where you
  put them, following the song again 4 s after you stop.
- **Keys** (while the phone has the keyboard): Space play / pause, ← / →
  seek 5 s, Shift+← / → previous / next song, Tab Now playing / Lyrics,
  S shuffle, R repeat (off → playlist → track).
- **Several players open**: a chip at the top picks one. The bar and the
  media keys follow that pick until the player closes.
- There's no queue tab: Quickshell can't read a player's queue.

Where lyrics come from, first that has them wins:

1. The song file's own tags (`SYNCEDLYRICS`, `LYRICS`, `UNSYNCEDLYRICS`,
   `LYRICS-<language>`), read with `ffprobe`. Needs the player to say where
   the file is (`xesam:url`), which local players do.
2. A `.lrc` file beside the song with the same name.
3. lrclib.net, by artist, title, album and length; answers are cached in
   `~/.cache/vesta/lyrics/` (a "no lyrics" answer is asked again after a
   week). Turn this off in Settings → Phone → **Fetch lyrics online** (it
   sends the artist and title to lrclib.net).

Word-by-word timing (enhanced LRC, `<00:12.34>word`) beats line timing,
which beats plain text: if the song's own lyrics aren't timed word by word,
lrclib.net is still asked, and its answer wins only if it's better. With
word timing, the line being sung fills in as it's sung.

### Clock

Four tabs: **Alarms**, **Timer**, **Stopwatch**, **Pomodoro**. They keep
running with the phone closed, for as long as the shell runs.

- **Alarms**: a time, a label, the days it repeats (none = once), how long
  a snooze lasts (5, 10 or 15 min) and how many it gets (Default, 1, 3, 5,
  Forever or Off; Default is **Alarm snoozes** in Settings → Phone). Flip
  the switch to turn one off; tap it to change or delete it.
- **When something rings**: a looping sound and a notification with
  **Stop** and **Snooze**; with the phone open, the same card shows over
  whatever app is up (Enter stops it). Left alone for a minute, an alarm
  snoozes itself. Once its snoozes are used up it stops and leaves a
  "Missed alarm" notice. A timer left ringing goes quiet
  after a minute and leaves "Timer done".
- **Asleep or shell stopped**: nothing rings late, and nothing wakes the
  machine. An alarm whose time passed meanwhile leaves a "Missed alarm"
  notice instead (once-only ones turn off).
- **Timer**: 1, 5, 10 or 15 minutes, or type minutes; pause, resume, reset.
- **Stopwatch**: laps, newest on top.
- **Pomodoro**: work, a short break, and a long break after every few work
  blocks (25 / 5 / 15 min, every 4, changeable below it). Each switch
  chimes and sends a notification.
- **Keys**: Tab or 1–4 switch tabs. Alarms: N new, ↑↓ pick, Enter edit,
  Space on / off, Delete twice removes. Timer / stopwatch / pomodoro: Space
  start / pause (skip for pomodoro), R reset, L lap. Ctrl+S saves the form.
- Alarms and pomodoro lengths are kept in `~/.local/state/vesta/alarms.json`.

### Calendar

A month with a dot under days that have events, and the picked day's
events below. **+** adds an event (title, day, all day or start / end
time, a reminder); tap one to change or delete it. Reminders become
notifications.

- Each event is its own `.ics` file in `~/.local/share/vesta/calendar/`, the
  layout [vdirsyncer](https://vdirsyncer.pimutils.org) syncs, so a CalDAV
  calendar can be pointed at this folder later. The folder is watched:
  files added or changed by other tools show up on their own.
- Changing an event written by another tool only rewrites its title,
  times and reminder; everything else in the file (attendees, repeat
  rules…) stays.
- Repeating events show on their first date only. Times with a timezone
  are read as local time.
- **Keys**: ← / → a day, ↑ / ↓ a week, Page Up / Down a month, T today,
  N new event, Enter opens the day's first event; Ctrl+S saves the form.
- An end time earlier than the start is the next day (22:00 → 1:00).

### Weather

Now (temperature, feels like, humidity, wind), the next 12 hours and the
week, from [Open-Meteo](https://open-meteo.com) (free, no account). Pick
your city in Settings → Phone (search, then click it), and °C or °F. The
city is only sent while the phone shows the weather, and a reading is
reused for 30 minutes; nothing polls while the phone is closed. Keys: R
refreshes, S opens Settings → Phone.

### Notes

Plain notes, saved as you type. Each is a Markdown file in
`~/.local/share/vesta/notes/` (or the folder set in Settings → Phone), so
any editor can open them. A note left empty is removed; the bin moves a note
to the trash. If a note changes in another editor while it's open here, the
phone shows the change (unless you've typed since it last saved).

- **Keys** on the list: N new note, ↑ / ↓ and Enter to open one, Delete
  twice moves it to the trash. Esc in a note goes back to the list.

### Phone (KDE Connect)

Listed when KDE Connect is installed and a paired phone is in reach: its
name and battery, **Ring** (to find it), **Send a file** (a file picker, then
each file is shared to the phone) and **Open KDE Connect** (pairing and the
rest). Clipboard sync and phone notifications stay KDE Connect's own job.

### Gallery

Your screenshots and recordings, newest first (the folders in Settings →
Phone; `~/Pictures/Screenshots` and `~/Videos/Recordings` by default). Tap
one to see it big: **Copy** (a picture goes on the clipboard as a picture),
**Open** (in your default app; recordings play there), **Delete** (tap
twice; it goes to the trash). Keys: arrows and Enter; in the big view ←/→,
C, O, Delete twice.

### Camera

- **Screenshot**: **Screen** (the focused monitor), **Region** (draw a box)
  or **Window** (click one). Saved, copied to the clipboard, and announced (click the notice to open
  the picture).
  A phone in the middle of the screen gets out of the way first; a pinned
  one is in the picture. Esc while drawing cancels. Keys: S, R, W.
- **Record**: the screen or a region, with the desktop's sound and/or the
  microphone. While it records, a red timer sits by the bar's clock; click
  it (or Stop) to finish. Keys: Space, M, D; Tab switches tabs.

### Clipboard

Everything you copy, text and pictures, newest first (kept by `cliphist`;
Vesta runs `wl-paste --watch cliphist store` and `wl-clip-persist` itself). Type to filter.
**Click** an item to paste it into the window you were in (Ctrl+Shift+V
for terminals); **Enter** only copies it. Delete removes the picked one;
**Clear all** asks twice.

**Replacing cursor-clip:** add the SUPER+V bind above, then remove
`hl.exec_cmd("cursor-clip --daemon")` from your autostart and the old
`SUPER + V` line from `binds/applications.lua`. Vesta runs `wl-clip-persist`
(a copy survives its app closing), so don't run another program that does
the same (cursor-clip's daemon, clipse, …): two of them fight over every
copy, which breaks the clipboard and can freeze the shell.

### Calculator

Tap the keys or type: digits, `+ - * / x %`, brackets; Enter or `=` for the
answer, Backspace, Delete to clear. `%` divides by 100. Answers this session
stay above it; tap one to use its sum again.

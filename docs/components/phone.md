# Phone

A phone on your desktop: a home screen with apps that each open inside it.
It comes up in the middle of the screen, or it can be pinned to the right
edge and stay there while you work. Every mode can dress it and give it its
own entrance (kind `phone`; Normal lifts it up from below).

Install: `./install.sh --components phone` (with any others you want).
Needs `ffmpeg` (for `ffprobe`), `curl` and `zenity`; KDE Connect is optional.

## Opening it

Add the bind to your Hyprland config (the installer never edits it):

```lua
hl.bind("SUPER + A", hl.dsp.exec_cmd("qs -c vesta ipc call phone toggle"))
hl.bind("SUPER + SHIFT + A", hl.dsp.exec_cmd("qs -c vesta ipc call phone pin"))
```

| Command | What it does |
|---|---|
| `qs -c vesta ipc call phone toggle` | Opens / closes it (pinned: gives it the keyboard, or gives it back) |
| `qs -c vesta ipc call phone open music` | Opens straight into an app: `home`, `music`, `kdeconnect` |
| `qs -c vesta ipc call phone close` | Closes it (pinned: gives the keyboard back) |
| `qs -c vesta ipc call phone pin` | Pins it to the side, or unpins it into the middle |
| `qs -c vesta ipc call phone state` | Prints what it's doing (for checking) |

Also: a click on the bar's clock toggles it, and a click on the bar's
media chip opens Music (a middle click there plays / pauses).

## The phone

A dark bezel around a rounded screen, with a status bar on top (time,
network, battery; just for looking) and a navigation bar at the bottom:
back (like Esc), home, pin / unpin, and while pinned, put away (like
Shift+Esc). Pinned, the bezel glows in the accent colour while the phone
has the keyboard, so you can see where your typing goes.

## In the middle, or pinned

- **In the middle**: the desktop dims behind it and it has the keyboard. Esc
  goes back to the home screen, then closes; a click outside closes.
- **Pinned** (the pin button, or SUPER+SHIFT+A): it sits on the right edge
  and windows shrink to make room. It never takes the keyboard by itself.
  SUPER+A (or a click on it, or `open <app>`) gives it the keyboard; Esc on
  the home screen, SUPER+A again or a click into a window gives it back to
  the window you were in.
- **Put away** (Shift+Esc, or the › button): it
  disappears and windows get the space back, but it stays pinned; the next
  SUPER+A brings it back.
- Pinned, put away and the monitor are remembered across restarts
  (`~/.local/state/vesta/phone.json`). If that monitor isn't connected, it
  docks on the focused one.

## Home screen

The time and date, what's playing (only while something plays; a click
opens Music), and the apps. The background is the desktop's wallpaper, or
the phone's own: set it in Settings → Phone, or press **Shift+Enter** on a
wallpaper in the wallpaper picker.

## Apps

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

### Phone (KDE Connect)

Listed when KDE Connect is installed and a paired phone is in reach: its
name and battery, **Ring** (to find it), **Send a file** (a file picker, then
each file is shared to the phone) and **Open KDE Connect** (pairing and the
rest). Clipboard sync and phone notifications stay KDE Connect's own job.

## Coming next

Clock (alarms, timer, stopwatch, pomodoro), Calendar, Weather and Notes;
then Gallery, Camera, Clipboard (replacing cursor-clip on SUPER+V) and a
Calculator. See `docs/superpowers/specs/2026-11-02-phone-design.md`.

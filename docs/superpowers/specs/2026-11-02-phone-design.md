# Phone — design

*Date: 2026-11-02. Vesta stage 1. User-decided unless marked "Claude's call".
The master spec lists a "phone-style UI" as a shared component that every mode
dresses and animates (Spidey webs it over, Sekiro slides it like a shoji, Iron
Man assembles it); this is that component.*

## Intent

A pocket device on the desktop: **general purpose, not one function**. The
user wanted a phone like SekaiPop's: a home screen of apps, where tapping an
app opens its screen inside the phone. Music (now playing + lyrics) is the
first app the user named; the rest were suggested by Claude and the user kept
all of them except a Messages app.

Success: SUPER+A, the phone comes up in the middle; tap Music and the lyrics
scroll with the song; pin it and it sits on the right edge while you work.
Check the weather, start a timer, grab something from clipboard history,
take a screenshot, without leaving the desktop or opening a separate program.

## Size and rounds

This is one design for the whole phone, **built in rounds**, each with its own
plan (Claude's call on the grouping; the user agreed to "phone + Music first,
the rest a few at a time"):

1. **Phone + Music + Phone app**: the phone itself (placement, pin, home
   screen, wallpaper, opening it), the Music app, and the Phone app (KDE
   Connect; user moved it into round 1).
2. **Clock, Calendar, Weather, Notes.**
3. **Gallery, Camera, Clipboard, Calculator.** Clipboard replaces cursor-clip.

The home screen shows an app's icon only once that app exists (and, for the
Phone app, only when KDE Connect is installed), so each round ships complete.

## The phone

### Placement (user decided)

- **Centre stage** by default: opens in the middle of the focused monitor with
  the desktop dimmed behind it, like the launcher. Esc or a click outside puts
  it away. It holds the keyboard while open (Exclusive, as the launcher does).
- **Pin**: a pin button on the phone docks it to the **right edge**, under the
  bar, where it stays open while you work (e.g. lyrics next to your editor).
  Unpinning returns it to the centre.
- Docked behaviour (Claude's call, user didn't object): it reserves its width
  so windows shrink to make room rather than sliding underneath; no dimming;
  it stays docked until unpinned, across mode switches, and the pinned state
  is remembered across a shell restart. Docked on the monitor it was pinned
  on.
- **Keyboard while docked** (user decided): the phone never takes the
  keyboard on its own, so typing in your windows is never stolen. It takes it
  when clicked, or when **called by a key** (SUPER+A, SUPER+V, an `open`
  IPC call), so you can type straight away (e.g. filter the clipboard). It
  hands the keyboard back to the window you were in as soon as you paste,
  press Esc on the home screen, or click back into a window.
- **SUPER+A while docked** (user decided): moves the keyboard to the phone;
  it does not close or unpin it. While the phone has the keyboard, a second
  key **hides it until the next SUPER+A, still pinned**: windows get the space
  back while it's hidden, and SUPER+A brings it back and focuses it. That key
  is **Shift+Esc** (Claude's call: Esc hands focus back, Shift+Esc puts the
  phone away), with a matching hide button next to the pin. Bar clicks also
  bring a hidden pinned phone back. "Pinned but hidden" is remembered across
  a restart like pinned.
- Size: a phone shape (roughly 9:19.5), around 400 px wide by default at scale
  1, fitting the monitor's height (Claude's call; builder tunes).
- **Esc inside an app goes back to the home screen first**, then a second Esc
  closes (like sysmon's search-then-close; Claude's call). When docked, Esc on
  the home screen hands the keyboard back instead of closing (it would
  otherwise un-dock by surprise).

### Opening it (user decided)

- **SUPER+A** (the user's old hyprtasking bind there is no longer loaded).
  The user adds the bind themselves: `qs -c vesta ipc call phone toggle`.
- IPC: `toggle`, `open`, `close`, and `open <app>` (e.g. `open music`,
  `open clipboard`) to open straight into an app (Claude's call).
- **Bar clock** click opens it on the home screen.
- **Bar media chip** click opens it on Music (Claude's call on the buttons:
  left click opens Music when `phone` is installed, middle click play/pause;
  without `phone` the chip keeps today's click-to-play/pause).
- **SUPER+V** (round 3) opens it on Clipboard.
- Opens after other Vesta panels have closed, the same way the launcher waits
  (`LauncherPanel.showing`), because of Hyprland's keyboard hand-off when a
  layer unmaps.
- If the phone is already docked, opening it (any way) brings that app up in
  the docked phone instead of a second, centred one (Claude's call).

### Home screen (user approved the mockup)

Top to bottom:

- **Big clock, date, weather glance** (temperature + icon; hidden until
  Weather exists and a city is set).
- **Now-playing strip**: only while a player has a track. Cover, title,
  artist, play/pause and next. Tapping the strip opens Music.
- **App grid**: Music, Clock, Calendar, Weather, Notes, Gallery, Camera,
  Clipboard, Calculator, Phone (as they arrive per round). Fixed order, no
  rearranging (Claude's call).

### Wallpaper (user agreed to Claude's proposal)

- **Default**: the current desktop wallpaper, cropped to the phone's shape and
  slightly darkened so the clock and icons stay readable. Follows wallpaper
  changes.
- **Own phone wallpaper** (optional): a setting with an image path; the
  wallpaper picker gains a **"Set as phone wallpaper"** action (only when
  `phone` is installed). Clearing it returns to the default.
- **Themed modes** bring their own phone wallpaper (later, with the modes).
- **Music app** uses the blurred album cover as its background; the home
  screen keeps the wallpaper.

### Modes

New choreography kind **`phone`** (Normal: a `FadeSlide` rising from below, a lift-up feel; Claude's
call), so themed modes can give it their own entrance later. Every phone
screen draws from `Theme` (colours, font), so it works in light/dark and
every palette. Themed dressing (Spidey's web, shoji, Iron Man assembly) is
not built now.

## Apps

### Music (round 1; user picked layout B)

- **Now playing** (default view): big cover art, title, artist — album,
  progress bar (draggable when the player can seek), time elapsed / total,
  shuffle, previous, play/pause, next, repeat (each shown only if the player
  supports it).
- **Lyrics** tab: full-screen karaoke view; the current line is large and
  bright, the lines around it dim, and it scrolls along. A slim header holds
  a cover thumbnail, the song name, and **small previous / play-pause / next
  buttons** (user: "small controls near song name"). **Tapping a line seeks
  there** when the player can seek. Plain (unsynced) lyrics just show as
  scrollable text. No lyrics found: a quiet "No lyrics" message.
- **Queue** tab: only if the player exposes the MPRIS track list (Claude's
  call; most players, fooyin included, may not, in which case the tab is
  absent).
- Which player: the same rule as the bar (`Media`: the playing one, else the
  first open). A small switcher when several players are open (Claude's call).
  The pick is **shared**: it's stored in `Media`, so the bar chip and media
  keys follow it too; when that player closes, `Media` falls back to the
  automatic rule (Claude's call).
- **Lyrics sources**, first that has them wins (user named the first):
  1. **The song file's own tags**: `SYNCEDLYRICS`, `LYRICS`,
     `UNSYNCEDLYRICS` (and ID3 `USLT`). Text with `[mm:ss.xx]` timestamps is
     treated as synced. The file path comes from the player's `xesam:url`
     when it's a local `file://` URL; read with `ffprobe` (installed).
  2. **A `.lrc` file** next to the song with the same name.
  3. **LRCLIB** (lrclib.net, free, no key), by artist / title / album /
     duration. Results are cached under `~/.cache/vesta/lyrics/`. A setting
     **"Fetch lyrics online"**, on by default, turns this off (Claude's
     call: it sends song names to a website).
- Background: the blurred album cover.

### Clock (round 2)

Tabs: **Alarms, Timer, Stopwatch, Pomodoro**.

- Alarms and timers **ring even when the phone is closed** (the service runs
  as long as the shell does): a notification plus a looping sound until
  dismissed or snoozed (Claude's call). They don't wake the machine from
  suspend and don't fire while the shell isn't running (non-goal).
- Alarms: time, label, repeat days, on/off. Saved in `~/.local/state/vesta/`.
- Pomodoro: work/break lengths with sensible defaults (25 / 5, long break
  every 4), notification at each switch.

### Calendar (round 2; user: local now, maybe CalDAV later)

- Month view plus the selected day's agenda; add / edit / delete events
  (title, date, all-day or start–end time, optional reminder that becomes a
  notification).
- **Storage** (Claude's call): one standard iCalendar `.ics` file per event in
  `~/.local/share/vesta/calendar/` — the "vdir" layout that CalDAV sync tools
  (vdirsyncer) read and write, so sync can be added later without changing
  storage. The calendar watches the folder, so outside changes show up.
- Repeating events: not in the first version (Claude's call); events with a
  repeat rule written by something else are shown on their first date only.

### Weather (round 2; all Claude's call)

- **Open-Meteo** (free, no key): now, the next ~12 hours, and 7 days.
- Location: a city set in Settings (searched with Open-Meteo's geocoding).
  Until set, the app says "Set your city" with a button to Settings. No IP
  lookup.
- Fetched when the phone opens if the last reading is older than 30 minutes;
  nothing polls while it's closed. °C by default, with a °F setting.

### Notes (round 2; Claude's call)

- A list of notes and a plain-text editor; autosaves as you type.
- Each note is a Markdown file in `~/.local/share/vesta/notes/` (folder is a
  setting), so notes are usable from any editor. No rich formatting in the
  phone.

### Gallery (round 3)

- Recent screenshots and recordings, newest first, from the folders Camera
  saves to (`~/Pictures/Screenshots`, `~/Videos/Recordings`; settings).
- Tap to view big; actions: copy (image to clipboard), open in the default
  app, delete (to the trash via `gio trash`, never a hard delete).

### Camera (round 3)

- **Screenshot**: whole monitor, a region (slurp), or a window; saved to the
  screenshots folder and copied to the clipboard (Claude's call). Uses `grim`
  / `slurp` (installed). The phone hides itself before the shot.
- **Screen recording**: monitor or region, microphone/desktop audio on or off,
  with `gpu-screen-recorder` (installed). While recording, a small red chip
  in the bar shows elapsed time; clicking it stops (Claude's call).

### Clipboard (round 3; user decided to replace cursor-clip)

- History via **`cliphist`** fed by `wl-paste --watch cliphist store` (text
  and images), plus **`wl-clip-persist`** so a copy survives its source app
  closing (cursor-clip did this). Both installed. Vesta starts these watchers
  itself while `phone` is installed (Claude's call).
- **SUPER+V** opens the phone on Clipboard. Typing filters.
- **Click an item = paste it**: copy it, close (or, when docked, hand the keyboard back from) the
  phone so focus returns to the window you were in, then send the paste key.
  **Enter = copy only**, so you paste yourself (user decided both).
- Paste key: Ctrl+V, but Ctrl+Shift+V for terminals (kitty and other known
  terminal classes); sent with `wtype` (installed) after focus is back.
- Delete an item; clear all (with a confirm).
- The user removes cursor-clip from their autostart and SUPER+V bind when
  round 3 is installed; docs say so.

### Calculator (round 3; Claude's call)

Keypad plus typed expressions (+ − × ÷, %, parentheses, decimals), a running
result, and this session's history (tap to reuse). Evaluated by a small
parser of its own, never JavaScript `eval`.

### Phone (round 1; KDE Connect)

Shown only when KDE Connect is installed and a device is paired: device name,
battery, **ring my phone**, **send a file** (file picker), and a button to
open KDE Connect's own settings for pairing. Clipboard sync and phone
notifications stay KDE Connect's job. Read through `kdeconnect-cli` / its
D-Bus interface.

## Non-goals

- A Messages app (user dropped it).
- Themed dressing per mode (comes with the themed modes).
- CalDAV sync and repeating events (later).
- Alarms that wake the machine from suspend.
- Rearranging, hiding or adding apps on the home screen; third-party apps.

## Anti-goals

- Stealing keyboard input while docked.
- Anything polling while the phone is closed, except alarms/timers (which
  only keep their own timers) and the clipboard watcher.
- Pasting into the wrong window, or pasting before focus has returned.
- Deleting screenshots for good by accident (trash, not delete).
- Sending song names online when the user turned online lyrics off.

## Constraints

- Follows `docs/core.md`: the component reads services and never talks to
  the system directly. Expected new services (names are the builder's):
  `PhonePanel` (open / docked state, current app, `toggle()`, `open(app)`,
  `close()`), `Lyrics`, and per round `Alarms`, `Calendar`, `Weather`,
  `Notes`, `Screenshots`/`Recorder`, `Clipboard`, `KdeConnect`. `Media` is
  extended (position, length, cover, seek, shuffle/repeat, url) rather than
  duplicated.
- Pure logic in `services/lib/*.js` with `tst_*.qml` tests: LRC parsing and
  current-line lookup, tag text → synced/plain, `.ics` read/write, the
  calculator parser, Open-Meteo parsing, cliphist list parsing, the terminal
  paste-key rule.
- Commands run in list form (no shell strings with file names or clipboard
  text spliced in).
- One component, **`phone`** (`components/phone/`, each app in its own
  subfolder or file), installable alone; `install.sh` knows it and its
  dependencies per round (`ffprobe`/`ffmpeg`, `curl`, `cliphist`,
  `wl-clipboard`, `wl-clip-persist`, `wtype`, `grim`, `slurp`,
  `gpu-screen-recorder`, optional `kdeconnect`). Bar and wallpaper picker
  integrations only appear when `phone` is installed.
- Settings get a Phone section (phone wallpaper, online lyrics, weather city
  and units, notes/screenshot/recording folders) — added in the round that
  needs each.
- Small, readable files; a `qmldir`; component guide `docs/components/phone.md`
  (including the SUPER+A / SUPER+V binds to add and cursor-clip removal).

## Left to the builder

Exact sizes, icons, transitions between home and apps, the layout inside each
app beyond what's above, how lyrics scrolling is animated, cache formats, and
message wording, within the rules above.

# Settings — design

*Date: 2026-10-24. Vesta stage 1, step 3 of "quick settings + settings"
(see `2026-10-23-quick-settings-design.md`; step 2 was
`2026-10-24-idle-power-design.md`). The scope below was agreed on
2026-10-23 while brainstorming quick settings and extended on 2026-10-24.*

## Intent

Every choice Vesta makes is in `~/.config/vesta/settings.json`, and the only
way to change one is to edit that file by hand. The user rarely changes
settings ("once everything is set up, there is not much to change"), but
when they do they want one tidy place for it. They also want that place
to cover the system as well as Vesta: displays, sound devices, keyboard and
touchpad, power. Without that they'd have to go back to Hyprland's config
files or other tools.

Success: every Vesta setting, and the agreed system settings, can be seen
and changed from one panel. What it shows is always what's really in
effect. Nothing the user does there can leave them stuck, for example with
a dead screen.

## Goals (user-decided unless marked)

New component **`settings`** (`components/settings/`), installable on its
own like every component.

### The window

- A **floating panel centred on the focused monitor**, with a **sidebar of
  pages** on the left and the chosen page on the right. The user picked
  this from four mockups (the others were one long scrolling page, pages
  inside quick settings, and an edge drawer). Size about 760 × 520
  *(Claude's call)*.
- **Opens and closes** from:
  - the **⚙ Settings button** in quick settings' bottom row. It is hidden
    today and shows once this component is installed. Clicking it closes
    quick settings and opens Settings.
  - IPC `qs -c vesta ipc call settings toggle`, and
    `qs -c vesta ipc call settings open <page>` to open a given page
    *(Claude's call)*;
  - a key: **SUPER+comma** *(Claude's call; checked free in the user's
    binds)*. As with SUPER+S, the user adds the bind to their own hypr
    config, because Vesta doesn't edit it. The component doc gives the
    line to add.
  - It **closes** on Esc, a click outside, or the key again, like quick
    settings. The one exception: while the displays "keep these settings?"
    countdown is running, Esc means **revert** and doesn't close.
- Motion through `ModeSurface { kind: "panel" }`. Normal fades and slides
  it in like the other panels. The themed dressing (a Greek god per page,
  Riptide's blade as the panel edge, Spidey's web holding it) comes with
  those modes later, so pages must stay ordinary items a mode can wrap.
- **Every change applies and saves immediately**; there is no Apply button
  *(Claude's call)*. The one exception is displays (below).
- The window takes keyboard focus while open, because some pages have text
  fields.
- A page whose service or component isn't installed is left out of the
  sidebar. For example, Power's idle section is hidden without the `idle`
  component, the same way quick settings hides its Stay awake page.

### Pages (sidebar order *(Claude's call)*)

**1. Look**
- Mode (the installed modes), Normal palette ("Wallpaper" plus every
  family in `palettes/`), dark/light, Normal's lock theme (the installed
  Darwan themes plus "Darwan's own", which stores `""`).
- **Motion:** speed, a multiplier from 0.5× to 2× (default 1×), and a
  **reduce motion** switch (default off). Reduce motion makes Vesta's
  surfaces appear and disappear instantly. Both are honoured by
  `ModeSurface` and every choreography, so modes can't ignore them. They
  only affect Vesta's own surfaces, not Hyprland's window animations
  *(Claude's call)*.

**2. Bar**
- Position: **top** (default) or **bottom**. Panels that hang from the bar
  (quick settings, notification history) and the bar's popups open from
  whichever edge the bar is on.
- Clock: 24-hour (default, as today) or 12-hour; show seconds (default
  off; the clock only ticks every second while seconds are shown).
- Which items show: each of the bar's optional items (media chip, tray,
  notification bell, the status indicators) can be hidden. Workspaces and
  the clock always show *(Claude's call)*. The builder takes the exact
  list from `components/bar/`.

**3. Notifications**
- Popup position: top-center (default; where popups are today),
  top-right, top-left, bottom-right, bottom-left.
- Default popup timeout, used when an app doesn't set one (seconds;
  critical notifications still stay until dismissed).
- **Do-not-disturb schedule:** off (default), or from–to times (e.g.
  22:00–07:00). The bell or tile still toggles DND by hand, and a manual
  toggle holds until the next scheduled boundary *(Claude's call)*.
- **DND while fullscreen:** popups are held back while a fullscreen window
  is focused (default off).
- **Muted apps:** a list of apps seen in the notification history, each
  with a mute switch. A muted app's notifications skip the popup and go
  straight to history *(Claude's call: muted means quiet, not deleted)*.

**4. Displays** (system; see "Hyprland-owned settings")
- One card per connected monitor, labelled with its name and description:
  - **mode**: resolution and refresh rate, from that monitor's available
    modes;
  - **scale**: preset steps 1, 1.25, 1.5, 1.75, 2 *(Claude's call)*;
  - **position**: an arrangement view with draggable rectangles that snap
    edge to edge;
  - **enabled**: on/off. The last enabled monitor can't be turned off.
- **"Keep these settings?"** After any display change, a 15 s countdown
  with **Keep** and **Revert** appears on every monitor. Timeout, Esc or
  Revert puts back exactly what was there before. Only Keep saves the
  override. This applies to every display change, so a bad mode can't
  strand the user.

**5. Audio** (system)
- Output device and input device: lists of PipeWire sinks/sources; picking
  one makes it the default.
- Output and input volume and mute (same `Audio` service as the OSD and
  quick settings).
- **Per-app volume:** every app currently playing or recording, each with
  a volume slider and mute.

**6. Power** (existing keys from the idle spec, plus new ones)
- When idle: plugged-in lock time; on-battery lock, screen-off and sleep
  times; idle sleep action; lid action.
- Smart stay-awake: fullscreen, media.
- Battery: power saver below, low warning, critical level, critical action.
- **Commands (new, user-decided):** the command for **suspend** (default
  `systemctl suspend`) and for **hibernate** (default
  `systemctl hibernate`). Text fields, each with a "reset to default" link
  *(Claude's call)*. Everything in Vesta that sleeps the computer uses
  them: idle sleep, lid, the battery critical action, and later the power
  screen. They are run through `sh -c`, so the user can write a pipeline.
  The `VESTA_SLEEP_COMMAND` test hook keeps priority over them.
- Power profile isn't here; quick settings already has it.

**7. Night light**
- On/off (the existing `nightLight` key, the same switch as the quick
  settings tile).
- **Temperature** (user-decided to come with Settings): 2500–6500 K, default
  4500 K (today's fixed value). Changing it while on re-applies straight
  away.
- **Schedule** (user-decided to come with Settings): off (default), or
  from–to times (default 20:00–07:00 when first turned on). At the "from"
  time night light turns on; at the "to" time it turns off. The tile
  still toggles it by hand, and a manual toggle holds until the next
  boundary *(Claude's call, same rule as the DND schedule)*.

**8. Keyboard & touchpad** (system; see "Hyprland-owned settings")
- Keyboard layout: **one** layout (user-decided: single layout, since
  nothing in their setup switches layouts), picked from the system's xkb
  layout list (`/usr/share/X11/xkb/rules/evdev.lst`); repeat rate and
  repeat delay.
- Touchpad: natural scrolling, tap-to-click, pointer speed
  *(Claude's call: pointer speed added, since it's the usual third
  touchpad knob)*.

### Hyprland-owned settings: what Settings shows and when it wins

User-decided behaviour: Settings **shows what Hyprland's config currently
sets**. If the user changes something in Settings, **that overrides the
hypr config**. If the user later edits the hypr config, **the new config
value shows in Settings** and wins. In short, the last change wins, from
either side, **per setting**.

How *(Claude's call)*:

- Settings never stores a copy of these values for display. It **reads
  them live** from Hyprland (`hyprctl monitors all -j`,
  `hyprctl getoption … -j`, or Quickshell's Hyprland module) every time it
  shows them.
- Vesta **never writes `~/.config/hypr`** (existing rule). A change made in
  Settings is applied live with `hyprctl eval` and saved in
  `settings.json` under `hyprOverrides` as an **override**. Each override
  records two things: the value the user chose, and the value Hyprland had
  just before it was applied (the **base**, which is what the config
  said).
  - Keys are per setting, e.g. `input:kb_layout`,
    `input:touchpad:natural_scroll`. Monitors are keyed by the monitor's
    **description**, not its connector name, so a monitor keeps its
    override when plugged into another port.
- **The check.** It runs at startup, after every Hyprland
  `configreloaded` (the user's own reloads and Vesta's mode-leave
  reload), and when a monitor is connected. For each override, read the
  live value:
  - **live = base**: the config hasn't changed, so re-apply the override.
  - **live = the chosen value**: it's already in effect (for example, the
    shell restarted without a Hyprland reload). Keep it and do nothing.
  - **anything else**: the user edited their config, so **drop the
    override**. The new value now shows in Settings.
- **Ordering.** On `configreloaded`, the live values are read **before**
  Vesta re-applies anything, meaning the mode's Lua (already done by
  `core/Hypr.qml`) and the overrides. Otherwise the check would compare
  against Vesta's own values. This means `core/Hypr.qml` grows to own the
  overrides too, so one queue keeps every Hyprland command in order.
- **Monitors are one override each** (mode, position, scale and on/off
  together), because Hyprland applies them together in one `hl.monitor`
  rule. Their check differs in two ways *(Claude's call)*:
  - The user's rule places monitors with `position = "auto"`, so a
    monitor's real position depends on what else is connected and can't
    show whether the config changed. **Only mode, scale and on/off are
    compared** with the base. Position never causes a drop.
  - **When a monitor is plugged in, its override is only re-applied**,
    never dropped. Drops happen only at startup and on `configreloaded`.
  - The trade-off: if the user changes only a monitor's position in their
    hypr config, the Settings arrangement keeps winning until "Reset to
    Hyprland config" on the Displays page. The component doc says so.
- An override on a monitor that isn't connected stays saved and is checked
  when that monitor appears.
- Each of these pages has a **"Reset to Hyprland config"** link that drops
  all of that page's overrides and runs `hyprctl reload` *(Claude's call)*.
- A hand edit of `hyprOverrides` in `settings.json` applies live, like any
  other setting.
- The decision rule (keep / re-apply / drop) is a pure function in a `lib/`
  JS file with unit tests.

### New `settings.json` keys (flat, like the rest; defaults)

| key | default | values |
|---|---|---|
| `motionSpeed` | 1 | 0.5–2 |
| `reduceMotion` | false | bool |
| `barPosition` | `"top"` | `"top"`, `"bottom"` |
| `clock24h` | true | bool |
| `clockSeconds` | false | bool |
| `barHidden` | `[]` | names of hidden bar items |
| `notifPosition` | `"top-center"` | `"top-center"`, `"top-right"`, `"top-left"`, `"bottom-right"`, `"bottom-left"` |
| `notifTimeout` | the current default | seconds |
| `dndSchedule` | false | bool |
| `dndFrom` / `dndTo` | `"22:00"` / `"07:00"` | `"HH:MM"` |
| `dndFullscreen` | false | bool |
| `mutedApps` | `[]` | app names |
| `suspendCommand` | `"systemctl suspend"` | shell command |
| `hibernateCommand` | `"systemctl hibernate"` | shell command |
| `nightLightTemp` | 4500 | 2500–6500 K |
| `nightLightSchedule` | false | bool |
| `nightLightFrom` / `nightLightTo` | `"20:00"` / `"07:00"` | `"HH:MM"` |
| `hyprOverrides` | `{}` | `{ key: { value, base } }` |

Each key gets a short comment in `core/Settings.qml`, like the existing ones.

### Services touched (Claude's call where they don't exist yet)

- `Settings` (core): the keys above.
- `Hypr` (core): owns the overrides (apply, the check, reset), in the same
  queue as the mode Lua.
- `Session`: suspend and hibernate run the configured commands.
- `NightLight`: temperature and schedule.
- `Notifs`: position, default timeout, DND schedule, DND while fullscreen,
  muted apps.
- `Audio`: device lists, setting the default device, per-app streams.
- New `Displays` and `Input` services: read the live values, apply changes,
  and run the displays countdown.
- `ModeSurface` and the Normal choreography: the motion speed and reduce
  motion settings.
- The bar: position, clock format, hidden items. Quick settings and
  notification history open from the bar's edge.
- A component doc, `docs/components/settings.md`, and the new keys in
  `docs/core.md`.

## Non-goals

- **Mode sounds settings** (mute and volume). They were agreed, but Vesta
  plays no sounds yet. They'll be added when sound playback is built, not
  as controls that do nothing *(Claude's call)*.
- The themed dressing of the panel (gods, Riptide, webs), which comes with
  each mode.
- Wi-Fi and Bluetooth pages (quick settings has them), and the power
  profile (also quick settings).
- Keybind editing, default apps, locale/date/time, wallpaper (its own
  later picker), autostart.
- A night-light schedule based on sunset/sunrise (that needs a location).
- Charge limits (this battery has none), the power screen, the system
  monitor.
- Monitor rotation, mirroring, VRR, HDR/colour.

## Anti-goals

- Writing anything in `~/.config/hypr`.
- A display change that leaves the user with no usable screen and no way
  back.
- Settings showing a value that isn't what's actually in effect.
- An edit to the hypr config being silently overwritten by an old Settings
  change.
- Controls that change nothing.

## Constraints

- Quickshell, same structure as the other components. `qs.core` and
  `qs.services` only; a `qmldir` in the component folder; small, readable
  files, because the user reads every change.
- Hyprland 0.56 with the **Lua config**: values are applied through
  `hyprctl eval` with Lua. The builder confirms the Lua calls for monitors
  (`hl.monitor({...})`, as the user's `outputs/init.lua` uses) and for
  input options before relying on them. The user's monitor rule is a
  catch-all (`output = ""`), so a per-monitor override must be applied as
  a rule for that monitor (by description) that takes precedence.
- Test hooks must keep any test from sleeping the machine, changing real
  displays or input, or writing the real `settings.json`.

## Left to the builder

- Widget look and spacing (theme tokens, like the other panels).
- Exact `hyprctl` / Lua calls and how the live values are read.
- How the arrangement view drags and snaps.
- How pages are split into files.

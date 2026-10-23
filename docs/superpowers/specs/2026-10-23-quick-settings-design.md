# Quick settings — design

*Date: 2026-10-23. Vesta stage 1, step 1 of "quick settings + settings"
(see `2026-10-23-multimode-shell-design.md`). Step 2 is idle & power (Vesta
replaces hypridle), step 3 the Settings page; each gets its own design.*

## Intent

The everyday switches, one click or key away: turn Wi-Fi, Bluetooth,
do-not-disturb, caffeine, power profile and night light on and off, and
connect to a different or new Wi-Fi network or Bluetooth device without
leaving the desktop. The user picked mockup **B**: toggles, plus volume and
brightness sliders, plus a bottom row.

## Goals

- New component **`quicksettings`** (`components/quicksettings/`),
  installable on its own like every component.
- **Opens** (and closes) from:
  - clicking the Wi-Fi/network or Bluetooth icon in the bar (both open the
    same panel, not straight into a list — *Claude's call*);
  - **SUPER+S** (free in the user's binds), via IPC
    `qs -c vesta ipc call quicksettings toggle`;
  - closes on Esc, a click outside, or the same key/click again (same
    behaviour as the notification history panel).
- **Placement:** drops down under the bar at the top right, on the focused
  monitor; motion through `ModeSurface { kind: "panel" }` like the history.
- **Contents, top to bottom:**
  1. Header: "Quick settings" and the date.
  2. **Tiles** (2 columns), each a toggle; label + current state underneath:
     - **Wi-Fi** — on/off; shows the connected network. A `›` opens the
       Wi-Fi list.
     - **Bluetooth** — on/off; shows the connected device. A `›` opens the
       Bluetooth list.
     - **Do not disturb** — the same DND as the notification bell.
     - **Caffeine** — keeps the computer from idling into lock, screen-off
       or sleep while on (Wayland idle inhibitor: respected by any idle
       watcher — hypridle, which isn't running on this machine right now,
       and Vesta's own idle handling in step 2).
     - **Power profile** — click cycles power saver → balanced →
       performance (power-profiles-daemon, running on this machine); "on"
       look when not balanced.
     - **Night light** — warmer screen on/off (`hyprsunset`; manual here,
       schedule and temperature come with Settings).
  3. **Sliders:** output volume and screen brightness (existing `Audio`
     and `Brightness` services; same steps/limits as the OSD).
  4. **System teaser row** — live CPU %, memory used, CPU temperature.
     Clicking it will open the full system monitor later; until that exists
     it is not clickable.
  5. **Bottom row:** battery % and time left (hidden without a battery),
     a **Settings** button (opens the Settings page once it exists; hidden
     until then) and a **Power** button (opens the power screen once it
     exists; hidden until then).
- **Wi-Fi list** (replaces the panel content; `‹` goes back):
  - connected network first, then saved, then others by signal;
    lock icon for secured ones;
  - click a saved/open network to connect; a secured new one shows a
    password field inline, Enter/Join connects; a wrong password says so
    and keeps the field;
  - "Forget" for saved networks *(Claude's call)*;
  - scanning runs while the list is open, not otherwise.
- **Bluetooth list** (same pattern):
  - connected devices first (with battery % when the device reports it),
    then paired, then nearby discoverable ones;
  - click a paired device to connect/disconnect; click a nearby one to pair
    and connect; discovery runs only while the list is open;
  - **devices that need a pairing code** (PIN or "confirm this number":
    phones, many keyboards): Quickshell's Bluetooth module can't answer
    those prompts and no pairing agent runs here, so when pairing fails
    for that reason the device shows **"Needs a code — pair in
    bluetuith"**, which closes the panel and opens `bluetuith` (installed;
    it registers its own agent) in the user's terminal (`kitty -e
    bluetuith`). User-decided: open bluetuith for code pairing.
  - "Forget" for paired devices *(Claude's call)*.
- **Bar:** a Bluetooth icon joins `Indicators` (shown while Bluetooth is on;
  connected vs on differ) *(Claude's call)*; the network and Bluetooth icons
  open quick settings only when the component is installed (otherwise
  clicking does nothing, as with the Bell).

## Services (written once, reused by Settings and the Iron Man HUD)

- `Network` (exists; extend): Wi-Fi on/off, network list, connect, connect
  with password, forget, scanning on demand — Quickshell `Networking`
  (has `wifiEnabled`, `scannerEnabled`, `connect`, `connectWithPsk`,
  `forget`, `connectionFailed`).
- `Bluetooth` (new): adapter power, devices, pair/connect/disconnect/forget,
  discovery on demand — Quickshell `Bluetooth`.
- `PowerProfile` (new): current profile, set/cycle — power-profiles-daemon
  (Quickshell `Services.UPower` power profiles, or `powerprofilesctl`).
- `Caffeine` (new): on/off, one `IdleInhibitor` while on; state survives a
  shell restart *(Claude's call: no — caffeine resets to off on restart, so
  it can't be forgotten on)*.
- `NightLight` (new): on/off via `hyprsunset` (started/stopped by Vesta);
  default temperature 4500 K until Settings adds the choice. *(Claude's
  call)* The on/off state is saved in `settings.json` and re-applied when
  the shell starts (a warm screen left on is harmless, unlike caffeine).
- `SysStats` (new): CPU %, memory, CPU temperature, polled about every
  2 s only while something shows them.
- `Notifs` (exists): DND.

## Non-goals

- The Settings page, schedules (night light, DND), idle timers, the power
  screen, the system monitor — later steps.
- VPN, ethernet details, hotspot, airplane mode.
- Per-app volume and audio device switching here (Settings step).
- Media controls in the panel (the bar's media chip covers it).

## Anti-goals

- A panel that waits on hardware: toggles flip at once and show a pending
  state; a slow `nmcli`/BlueZ answer never freezes the UI.
- Scanning Wi-Fi or Bluetooth all the time (battery); only while a list is
  open.
- A password field that loses what you typed when the scan list refreshes.
- Breaking a bar-only install: no quick-settings code runs, no new
  services start, when the component isn't installed.

## Constraints

- Everything colour/font from `Theme`, motion through `ModeSurface`; input
  never waits for animation.
- New dependency: `hyprsunset` (pacman) for night light, in the
  component's `deps`; without it the Night light tile is hidden.
  `bluez`/`bluez-utils`, `power-profiles-daemon` and `bluetuith` (code
  pairing) are already installed here and go in `deps` too. The terminal
  is `kitty` (the user's SUPER+T); *(Claude's call)* make it one constant
  the Settings step can turn into a setting.
- Follow the repo's patterns: small files, pure logic in `.js` with
  qmltestrunner tests (sorting networks/devices, profile cycling, stats
  parsing), `qmldir` per folder, `scripts/smoke.sh` clean.

## Left to the builder

Exact sizes and spacing, icons, the order networks sort within a group,
how long a "connecting…" state shows before failing, and the SUPER+S bind
edit (the user approves edits to `~/.config/hypr` first).

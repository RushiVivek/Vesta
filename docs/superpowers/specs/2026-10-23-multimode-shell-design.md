# Multi-Mode Hyprland Shell — Design

*Date: 2026-10-23. Status: approved design. Stage 1 gets its own implementation plan.*

## Context — intent and the why

The user wants their own Hyprland desktop shell (like ML4W, noctalia, DMS) with five
**modes**: Spider-Man, Sekiro, Iron Man, Percy Jackson, and Normal. Inspiration:
prism-shell (local copy at `~/Scripts/Others/prism-shell`), Serpantinum, SekaiPop
(loves its phone-style UI).

The point is not reskinning. Each themed mode must change **how the desktop feels to
use** — motion, sound, timing, and in Sekiro's case actual interaction (parrying).
Looks alone are the fallback, not the goal.

Components must be modular: someone can install only the bar (or any subset).

It's mostly for the user's own machine; published on GitHub for anyone who wants it,
easy to install any part, no hand-holding.

The user will steer and test, not write code, but wants to **understand most of the
code well enough to question it**.

## Goals
- One shell, five live-switchable modes, sharing all system plumbing.
- Every component installable on its own; modes are optional packs.
- Fully replaces the current setup: wayle panel, dunst, swayosd, vicinae,
  `qs-wallpaperpicker`, and the hyprexpo overview. (Locking stays with Darwan.)
  `awww-daemon` stays as the wallpaper backend.
- Daily-drivable: animations never get in the way of work.
- Code readable by a non-author: small files, one job each, comments explain *why*.

## Non-goals (for now)
- Special-workspace behavior/config — explicitly deferred; it's not mode-dependent.
  (Themed animations for them come later too.)
- Minigames (one per mode, e.g. a pure parry game for Sekiro) — side quest, after the shell works.
- Controller-based parry — needs a gamepad reader daemon; parked.
- Guided installer, onboarding, support for other compositors.

## Anti-goals (failure even if it "works")
- Animations that make you wait. **Input never waits for animation.**
- Sounds that become maddening — must be subtle and mutable (user flagged as important).
- Parry mechanics that eat keystrokes or break normal typing.
- Copyrighted art (Marvel, FromSoftware, Riordan) committed to the public repo.
- Five forks of the same plumbing; a monolith where you can't take just the bar.

## Constraints
- Platform: CachyOS (Arch), Hyprland with the **Lua config** (`~/.config/hypr/*.lua`,
  `hl.bind(...)` with flag tables). Quickshell (`qs`) already installed.
- Hard motion rules (user-approved):
  1. Input never waits — a launcher accepts typing while flying in; a new workspace
     switch cancels an in-flight swing and retargets.
  2. Timing budgets: defaults ~200 ms panels, ~300 ms workspace swing; **final values
     decided after trying it**. Feel comes from curves, not duration.
  3. Repeats speed up — rapid hops/toggles shorten or skip the flourish.
  4. Performance must stay smooth (GPU-drawn).
  5. Sounds subtle, mutable.

## Architecture (decided in conversation; toolkit is Claude's call)

**Toolkit: Quickshell (QML).** Already installed, used by noctalia/DMS/Caelestia,
handles GPU animation, images, layer-shell surfaces, Hyprland IPC.

**Three layers:**
1. **Components** — standalone, each installable alone:
   bar, notifications, OSD (volume/brightness), launcher, quick-settings panels
   (wifi, bluetooth, audio), settings, overview, phone-style UI, wallpaper picker.
   (Lock screen is a Darwan/qylock theme, not a shell component — see below.)
2. **Shared services** — written once: network, bluetooth, audio, battery/power,
   brightness, notifications server, Hyprland events/dispatch, sound playback
   (respects mute), parry-window timing, mode state.
3. **Modes** — a pack of: colors/fonts, art, sounds, motion definitions (how things
   enter/leave/switch), Hyprland animation curves + window rules, and mode-unique
   pieces (each mode's overview, Riptide, etc.). Components ask the active mode how
   to appear/leave; anything a mode doesn't define falls back to Normal.

**Phone-style UI is a shared component**, not a Normal-mode feature — every mode
dresses and animates it (Spidey webs his phone over; Sekiro slides it like a shoji;
Iron Man assembles it).

**Mode switching** *(Claude's call)*: live, no restart, from settings or a keybind.
Switching also applies that mode's Hyprland animation config.

**Launcher scope (user decided)**: replaces vicinae. Stage 1 needs only: apps,
web search, file search, run terminal commands. Nothing else of vicinae's.

**Normal-mode colors (user decided)**: generated from the wallpaper by default
(like today's matugen-style `colors.lua`); option to pick a fixed predefined palette
instead (e.g. Catppuccin). Picking a wallpaper re-colors shell + Hyprland in Normal.
Themed modes bring their own fixed colors.

**Hyprland config ownership** *(Claude's call)*: the shell never edits files in
`~/.config/hypr`. Mode animation curves/rules are applied live via Hyprland IPC and
re-applied when Hyprland reloads. "Bar only" installs touch nothing in Hyprland.
Builder verifies this works with the Lua config; if not, fall back to one
shell-owned file the user `require`s once.

**Multi-monitor (3 outputs)** *(Claude's call)*: bar on every monitor; OSD,
notifications, launcher, panels on the focused monitor; workspace transitions
(swing/wave/scan) only on the monitor that's switching; Iron Man HUD frames every
monitor.

**Overview** *(Claude's call)*: the shell draws its own (replaces hyprexpo), with
live window previews via Quickshell screencopy; fall back to app icons if previews
prove too heavy across 3 monitors.

**Lock screen (user decided)**: not drawn by the shell. Locking is done by
**Darwan** (`/usr/bin/darwan`, a wrapper over qylock; source at
`~/Scripts/Others/darwan`, which the user contributes to). The user prefers it over
their own `silent-lock`, which stays retired. Authentication, idle,
screensaver and suspend remain Darwan's job.

- **Normal mode's lock = a Rei Darwan theme**, ported from Silent SDDM's
  `rei.conf` (`~/Scripts/Others/silent-lock/configs/rei.conf`; Silent's QML is the
  visual reference). The user has already started this: latest Darwan commit
  "Trying out rei theme (from silent sddm)", and an installed
  `/usr/share/sddm/themes/darwan-rei-waterfall` (appears based on
  `themes/pixel-waterfall`). Continue from that work, don't restart.
- The port lives **in the Darwan repo** (`themes/<rei-id>/`) and follows
  `darwan/docs/theme-contract.md`: `Main.qml` + `theme.conf` + `metadata.desktop`
  + `darwan.toml` + preview; no Quickshell imports; use the theme kit (`Custom`,
  `Background`, `Ambient`) so it supports user colors/motion and the screensaver's
  ambient/revealed looks; pass `darwan check`. Same theme serves SDDM login too.
- **Shell integration**: on mode switch the shell runs
  `darwan set lock.theme <mode's theme>`. Themed modes ship their own Darwan themes
  later (stage 5). Darwan also sets wallpapers/colors through the existing backend;
  the wallpaper picker must cooperate with that rather than fight it (builder: read
  Darwan README "Wallpapers" and "Desktop shells" sections).

**Login screen (SDDM)**: out of scope. Always qylock/Darwan or whatever the user
picks; the shell has no control over it.

**Media** *(Claude's call)*: MPRIS controls (e.g. fooyin) in bar and phone UI; the
OSD component takes over media keys from swayosd.

**Art** *(Claude's call)*: vector (SVG) for anything that moves/rotates/stretches
(wrist, web strands, cobwebs, Riptide) — crisp at any angle/size. User-found images
OK for static decoration but live in an **untracked local folder**; the repo ships
only original art.

**Repo & install**: one GitHub repo; a simple install script lets you pick
components and modes, pulling only their dependencies.

## Notifications & popups (added 2026-10-23, user decided unless marked)

Replaces dunst and swayosd. Vesta's own styling (Theme colours/font); dunst's look is not copied.

**Notifications**
- Vesta is the notification server. Popups appear top-center on the focused monitor, newest on top,
  inside a `ModeSurface` (kind `popup`) so modes restyle them (Spider-Man: yank) later.
- On a popup: **left click runs its default action**, **right click dismisses it**. Hovering pauses the timeout.
- Timeouts *(Claude's call)*: the app's own timeout if it sets one, else 5 s; critical never expires.
- IPC (for keybinds): dismiss the latest notification; toggle the history panel; toggle do-not-disturb; clear history.
- **Bell icon in the bar** opens the **history panel**. A dot on the bell shows unread since last opened *(Claude's call)*.
- **History: last 100, survives reboots** (saved to disk). Newest first. Click runs the default action
  when the app is still around to receive it *(after a restart, actions are gone, so click does nothing)*;
  × removes one; "Clear all"; do-not-disturb toggle in the panel header (popups stop, history still records)
  *(Claude's calls)*. Closes on click outside or Esc.
- Modularity: the bell only appears if the notifications component is installed.

**Popups for volume / brightness / keys (OSD)**
- Covers what swayosd did here: output volume up/down/mute, mic mute, brightness up/down, Caps Lock,
  Num Lock, media play-pause/next/previous/stop.
- Exposed as IPC calls; the user's `~/.config/hypr/binds/system.lua` is pointed at them (edited only with
  the user's OK). Shown bottom-center on the focused monitor *(Claude's call)*, inside a `ModeSurface`.
- Dunst and swayosd are removed from autostart only after the replacements are tested (with the user's OK).

## The modes

### Normal
A normal little desktop. No excitement. Clean, quick, conventional motion.
Also the fallback for anything another mode doesn't define.

### Spider-Man — "everything hangs off a web"
- Anything that moves is attached by a web: a web-line shoots from an anchor and
  pulls it into place with springy overshoot; leaving = web snaps or reels it out.
  Exceptions where it'd be a bad idea: typing, scrolling lists, dragging sliders,
  rapid repeats — those stay instant.
- **Panels stay tethered while open** (settings, wifi, …): the web holds them in
  place the whole time. Small panels hang from a single strand; big ones (settings)
  are **pinned into a corner cobweb**. Decorative cobwebs at panel corners/edges,
  never over content. *(Claude's guess: gentle sway on landing, then still; on close
  the web reels it back to its anchor.)*
- **Notifications get yanked**: grab and flick, web stretches and snaps, it flies
  off. *(guess: weak flick springs back)*
- **Workspace switch**: a web shoots **from the cursor** toward the side of the
  target workspace, latches, and yanks the view over with a small overshoot. A
  **wrist with web-shooter art appears at the cursor**, fires, recoils. With keyboard
  switching the web still comes from wherever the cursor is.
- Sound: "thwip" (subtle, mutable).
- **Overview**: workspaces as rooftops across a city skyline joined by web strands;
  you swing to the one you pick.

### Sekiro — "make most things parry-able"
- **Every motion gets a tell and a strike**: a tiny windup (glint/pull-back, ~50 ms)
  then a strike as it lands. The strike is the parry window.
- **Not parried** → lands normally, nothing lost. **Parried** → sparks, clang,
  *(guess)* small screen shake, satisfying jolt. Parry is a bonus, never a gate;
  windup must not block input.
- **What's parry-able**: things the user triggered — panels opening, launcher,
  workspace arrival, new app windows (via Hyprland events), OSD popups.
  Notifications too in principle, but see parry input rules below.
- **Parry input: Space.** Space only means "parry" during an armed parry window
  (~150 ms): the shell switches Hyprland into a temporary submap where Space = parry,
  then back. Rules *(Claude's calls)*:
  - Windows arm only for things the user triggered (key/click), not things that
    arrive while typing.
  - No window arms if the user typed in the last ~300 ms.
- **Deathblow** slash animation on window close.
- *(guess)* Posture bar fills with consecutive parries; filling it triggers a
  deathblow flourish. System gauges may use posture-bar styling.
- Looks: Japanese wooden/shoji windows as panel backgrounds, etc. Settings are
  styled, not interactive.
- **Overview**: not yet specified — builder/next brainstorm.

### Iron Man — "inside the helmet; a well-oiled machine"
- HUD is the main focus. The screen is the helmet interior: thin arcs, corner
  brackets, readouts at the edges. Battery = suit power, CPU = arc reactor output
  (ring gauges). Focused window gets targeting brackets. JARVIS-style status lines.
- Motion: fast, precise, stops dead, locks in — no wobble/overshoot. Panels assemble
  like the suit (segments slide, interlock, lock with a click); close = reverse.
  Sounds: quiet servo whirs, lock clicks.
- Workspace switch: HUD stays fixed while the world behind slides; scan-line sweep
  over the new workspace.
- Occasional blast: e.g. hold launcher key to charge a repulsor, release fires it
  open. Normal taps open it mechanically.
- **Overview**: holographic workspaces over Tony's workshop table; rotate and grab.
- User approved all of the above.

### Percy Jackson — "everything moves like water"
- Waves are the main focus. Panels wash in on a wave, recede like the tide. Fluid,
  rolling motion. Soft water sounds.
- Workspace switch: a wave rolls across; as it pulls back, the new workspace is revealed.
- **Riptide**: settings button is a pen; click → uncaps, extends into a bronze sword,
  blade sweeps out to become the settings panel's edge. Close → caps back to a pen.
- **Gods on settings pages**: some settings pages are dressed as a Greek god/goddess
  (colors, symbol, flavor line). **Random each open by default; each page has a pin
  (e.g. laurel icon) to lock the current god** to that page until unpinned.
- No parry or interactive mechanics.
- **Overview**: workspaces as cabins around Camp Half-Blood's green.

## Build order (each stage gets its own plan)
1. **Core + Normal mode** — all components listed above, daily-drivable, replacing
   wayle/dunst/swayosd/vicinae/qs-wallpaperpicker/hyprexpo, plus finishing the
   Rei Darwan theme (in the Darwan repo) as Normal's lock screen. The mode-hook seam must exist
   here even though only Normal uses it.
2. **Spikes** (throwaway, to prove feasibility):
   a. Spider-Man swing — sync Hyprland's real workspace transition with the
      shell-drawn web/wrist overlay.
   b. Sekiro Space-parry — submap arm/disarm timing without eating keystrokes.
3. Spider-Man mode.
4. Iron Man, Sekiro, Percy Jackson (order: user's pick).
5. Side quests: minigames, controller parry, special workspaces, themed lock screen
   & wallpaper picker per mode (user wants these mode-themed later).

## Code-readability rules (user requirement)
- Small files, one job each; no giant QML files.
- Comments explain *why* (especially timing, Hyprland sync, parry window).
- Changes land in steps small enough to read in one sitting, explained before testing.
- Short guide per component: what it does, services it uses, how a mode hooks in.

## Left to the builder
- Exact file/directory layout, QML module structure, config file format.
- How the mode-hook interface is shaped (as long as fallback-to-Normal holds and
  modes can supply both styling and full motion/choreography).
- Install script mechanics; dependency detection.
- Sound playback mechanism (e.g. QtMultimedia) and asset formats.
- Exact easing curves (tuned after trying).

## Verification (stage 1)
- Run the shell with `qs -p <repo>` alongside the current setup, then swap autostart
  lines in `~/.config/hypr/autostart` once each component works.
- Per component: launch it alone (proves standalone install), exercise it, confirm
  input is never blocked during animation.
- Mode switch live between Normal and a stub mode; confirm fallback for undefined
  behaviors and that Hyprland animation config changes.
- Install script: fresh install of "bar only" pulls only bar's deps and runs.

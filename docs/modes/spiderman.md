# Spider-Man mode

`modes/spiderman/`. Comic first: flat red and blue, black ink, a yellow pop.
Design: `docs/superpowers/specs/2026-11-09-spider-man-mode-design.md`.

```sh
qs -c vesta ipc call mode set spiderman
qs -c vesta ipc call mode set normal
```

## What it changes (round 1)

- **Vesta's colours**: navy base, blue surfaces, red accent, plus the optional
  `ink` (black lines) and `highlight` (yellow) roles.
- **The apps' colours**: `modes/spiderman/matugen.json` goes through your own
  matugen templates (`matugen json`), so kitty, GTK, yazi and
  `~/.config/hypr/colors.lua` turn a calmer navy, red and yellow. While the mode
  is on, setting a wallpaper keeps these colours.
- **The wallpaper**: the last one you used in the mode, the dusk skyline
  (`wallhaven-21z7w6.jpg`) the first time; if that file was deleted, a random
  one from the folder.
- **The cursor**: `vesta-spider`, for Hyprland and GTK, at your cursor size
  (Settings → Look → Cursor size). Settings → Look hides Palette, Scheme and
  Lock theme while the mode is on: they only change Normal.
- **Window borders**: 3 px, red when focused, black otherwise, square corners
  (through `hyprctl eval`; your config files are never edited).

## What it changes (round 2): the comic look

Every part of Vesta is drawn as a comic panel (`frames` and `style` in
`modes/spiderman/`):
- **The bar** is red with an ink edge on the side facing the windows.
  Workspaces are skewed blocks: yellow for the current one, blue with
  windows, navy when empty. The clock is in comic lettering, and accents on
  the bar turn yellow.
- **Panels and menus** are comic-blue panels with halftone dots, a 3 px ink
  outline and a hard ink shadow. Headings are Bangers in white with an
  ink drop, on red caption strips.
- **Controls inside panels** (tiles, buttons, choices, tabs, rows, fields)
  are white boxes outlined in ink with bold ink capitals, yellow when on or
  picked. Rows that are see-through in Normal (list entries) stay plain
  until hovered or picked. Switches and slider tracks are square and inked.
- **Notifications** are round white speech bubbles with the title in red
  Bangers and dark text; an urgent one is outlined in orange.
- **The OSD, overview cards, Alt+Tab items, the power ring and the system
  monitor's cards** are inked. The selected one is yellow.
- **The phone** has a red case, and inside it is a comic page over your
  wallpaper (or the phone's own; a Spider-Man mask picture suits it):
  - the time in red Bangers, letters a little apart, on a wide tilted
    yellow caption stacked on a second yellow plate; a small AM/PM beside
    it on a 12-hour clock (the phone follows the bar's 12/24-hour setting);
  - the short date ("Mon, 9 Nov") and the weather side by side on a white
    box under it;
  - what's playing in a white speech bubble;
  - app tiles red, blue and yellow in turn, each with a yellow starburst
    for its number key and its name on a white tag;
  - black status and navigation strips, the status time on a
    yellow block, white keys edged in yellow, and a spider for Home;
  - app names on white tags all the same length;
  - inside the apps, the same white inked controls as the panels, and
    headings and big numbers (timers, the temperature) in Bangers; delete
    buttons are red.
- **Corners** are square everywhere except things round by meaning
  (switches, dots, the power ring).
- **All other Vesta text** is Comic Neue, a comic hand, 15 % bigger than
  Normal's text because it runs small (apps keep their own fonts). On the
  red bar all text is full white.

Bangers and Comic Neue are SIL Open Font License (`fonts/OFL.txt`,
`fonts/OFL-ComicNeue.txt`). The halftone dot is
`art/halftone.svg`, rendered to `halftone.png` with
`rsvg-convert -w 7 -h 7`.

Leaving the mode puts back your wallpaper (and so your colours), your cursor
and your borders, even after a crash mid-mode (`docs/core.md`, "Mode look").

## Wallpapers

The mode's profile in the wallpaper picker, "Spider-Man", lists
`~/Pictures/vesta-modes/spider-man`. The wallpapers aren't in the repo (they
belong to their artists). To add more, put files in that folder, or use Keep
in the picker to copy one there. Any wallpaper can be set while in the mode,
and the mode's colours stay.

## The cursor

`modes/spiderman/cursor/`: SVG sources in `src/` (original art; hotspots in
`src/hotspots`), X11 alias names in `aliases`, and the built theme in
`vesta-spider/` (committed, so installing needs no tools). After editing a
drawing, run `modes/spiderman/cursor/build.sh` (needs `rsvg-convert`, `uv`
and `hyprcursor-util`). `install.sh` copies the theme to
`${XDG_DATA_HOME:-~/.local/share}/icons/` and marks the copy as its own: a
theme of yours with the same name is left alone, and the copy is removed
when the mode is no longer installed.

Another theme can be chosen for the mode in Settings → Look → Cursor in
Spider-Man; "Spider-Man's own" is `vesta-spider` again.

## The figures

The little Spider-Man (in the workspace swing, on panels and on urgent
notifications) comes from game sprite sheets you
download yourself; the art is never in this repo.

1. Put the sheets in `~/Pictures` (any folder under it):
   - **Marvel Cosmic Invasion** (PC), Spider-Man's playable-character rip:
     the folder with `Web.png` and one `NN [Skin]` folder per palette.
   - **Luka's** custom Spider-Man sheet (`... Spider-Man Characters -
     Spider-Man.png`).
2. Run `uv run modes/spiderman/sprites/build.py` (needs `uv`; Pillow is
   fetched for it). It writes ready frames to
   `${XDG_DATA_HOME:-~/.local/share}/vesta/sprites/<pack>/<skin>/` with
   `frames.json` (sizes, raised-hand points, the top end of each frame's web
   stub, which frame does what) and an
   `index.json` listing what was built. A pack it can't find is skipped.
   Rebuilding while Vesta runs is fine: each pack is swapped in whole.

What each pack is made of is `modes/spiderman/sprites/packs.json`: which
frames run, shoot, swing, flip, land, stand, rest (standing upright, on the
skyline), fall, fire and cling, hang and wave (Cosmic Invasion only: the
upside-down `Selectscreen*` frames used for visits), the web
tile and its splats, and (Cosmic Invasion only) the projectile web and its
burst, used to shoot cobwebs. A set without projectile art still builds; its
cobwebs just splat into place. Cosmic
Invasion's skins are the same frames recoloured, so the Default skin is
measured once and every skin is cut the same way. Luka's sheet has
alternate-palette figures too, but drawn in another pose, so it ships with
its default colours only.

## The web swing

Switching workspace from the keyboard plays a little side-scroller: Spider-Man
runs in along the bottom of the screen, fires a web at the top of the
incoming workspace's edge (**THWIP!**, with the thwip sound: see "Sound" below),
and the switch goes out. He swings
under the edge as the workspace slides in, lets go at halfway (the web snaps
back, its splat dissolves), tumbles, lands as the switch ends and disappears.

- **Your binds:** every keyboard bind that goes to a workspace, or moves the
  window and follows it, is rerouted through Vesta while the mode is on (on
  this machine SUPER+1–9, SUPER+U/I, SUPER+Page_Up/Down and their move
  versions). Leaving the mode gives them back. If Vesta isn't running they
  still switch, without the swing.
- **Quick presses** while he's out: the other way, he fires a new web from
  wherever he is and swings straight back; the same way, he fires the next
  web and keeps going. No windup and no THWIP word, but each web still
  thwips.
- **Moving a window along** (a move-and-follow bind such as SUPER+SHIFT+1):
  his other hand holds a second web on the window, pulling it across with
  him; it lets go with the first.
- **Switches Vesta didn't start** (SUPER+wheel, a swipe, the grid view) show
  him already swinging, from mid-air. The skyline overview plays its own.
- **Settings → Look → Switch animation:** the figure (Marvel Cosmic Invasion
  or Luka), its skin and its size (1×, 1.5×, 2×). Changes show on the next
  switch.
- **Without built figures** (see "The figures") only the web plays,
  drawn with `art/web.png`. Deleting the sprites while Vesta runs isn't
  noticed until the next restart (the files are watched, not the folder).
- **Reduce motion** turns it off: keys switch at once. Motion speed speeds it
  up together with Hyprland's slide. Only the switching monitor shows it.

**How it's built:** `Swing.qml` is a `SpriteSwitch` (the core sprite engine,
`docs/core.md`) listing moves, one file each in `moves/`: `RunIn`, `WebShot`
(its end is when the switch is dispatched), `WebSwing`, `LetGo`, `Land`. A
quick press plays `WebShot { quick: true }`, `WebSwing`, `LetGo`, `Land`. The
swing's maths is `lib/swing.js`. To add an animation (a wall-run, a flip
before landing), write a move and put it in the list; nothing else changes.

## Panels and popups on webs (round 4)

Everything that opens hangs off a web from the **top of the screen** (even
with the bar at the bottom):

- **Small panels** (quick settings, notification history, the specials
  menus, the spotlight): Spider-Man drops in from the top, webs the panel and
  pulls it down as he falls away; it bounces into place and hangs from a
  strand while it's open (a little lower than in Normal, so the strand
  shows). Closing, his hand pops down and yanks it back up.
- **The OSD and Alt+Tab** show up again and again, so they get the strand
  alone, never him.
- **Settings** drops into the middle on two webs running to the left and
  right edges of the screen, under the bar. Closing, the left web is cut
  (it hangs loose and fades), the panel swings on the right one like a
  pendulum, the web swinging with it, then falls off the screen.
- **The system monitor** fills the screen under the bar. He falls just
  ahead of it and, the moment its top comes onto the screen, shoots a web at
  each top corner; they burst into cobwebs sticking it to the bar (a set without projectile frames, like Luka, just splats them in).
  It closes like Settings, on its cobwebs.
- **Notifications** are shot down on a web. Clicking one (either button) or
  "Clear all": Spider-Man pops in at that edge of the screen, webs it and
  yanks it to him and away (without him, the web stretches and snaps and it
  flies off); webs run under the bubbles above; timing out or being closed by its app, the web reels it
  up. On an **urgent** one he clings to its side and leaves with it.
- **How often he shows up** on panels: Settings → Look → Figure → *Shows up
  on panels* (0–100 %; urgent notifications always). Without him the webs do
  it all; without built figures the webs use `art/web.png`.
- The wallpaper picker, app grid, phone and overview keep their old motion
  for now. The power screen has its own (below).

**How it's built:** each kind is a `SpriteChoreography` (core, see
`docs/core.md`) in `hang/`: `Hang` (`DropIn`, `PullIn`; out: `Yank`, or
`ReelUp` without him), `Pinned` (`PinDrop`; out: `SwingOff`), `Cobwebbed`
(`FallAndShoot`, drawing `Cobweb`; out: `SwingOff`) and
`BubbleWeb` (`ShotDown`, `Cling`; out: `Flick` when clicked, else
`ReelUp`). The moves move the panel themselves (`pose.target`), so web and
panel never drift apart. The maths (bounce, hang angle, swing-off, flick) is
`lib/tether.js`. Exits are long, so the pack keeps windows up 1.2 s
(`lingerMs`); `hangGap` and `fillScreen` (pack `style`) move the panels.

## The power menu: the broken screen

The power screen is not a ring here. Opening it takes a still of the
focused monitor, and Spider-Man's shadow swings closer behind it on a web
from the top of the screen. He breaks through the middle (a flash, the
screen shakes, glass flies at you) and comes out feet first past you. What
is left is the screen in six shards round a hole, one per action, in the
ring's order clockwise from the top: Lock, Suspend, Hibernate, Shut down,
Reboot, Log out. Each has its name and letter on it.

- **Choosing** works as it does on the ring: hold the letter, or pick with
  the arrow keys and hold Enter or Space, or hold the mouse on a shard. The
  selected shard comes out a little with a yellow edge. A hold cracks the
  shard, from the pointer or from the hole, and the cracks reach across it
  as the hold completes. A letter held while he is still coming through
  counts from the moment it went down; the mouse works once the names are
  in (about 1.2 s).
- **When an action runs**, its shard bursts into small pieces that fly out
  toward you and fall away.
- **Closing** without choosing (Esc, a click on the hole, a click on
  another monitor) pulls the glass back together, and the hole's pieces fly back in one by one.
- The still is a picture, so a video playing on that screen stops in it
  while the menu is open. If no still can be taken, the shards are plain
  dark glass. With Reduce motion the menu opens already broken.

The figure is `art/leap.png`. The view is `Shatter.qml` (with
`ShatterFigure.qml` for him and `ShatterStill.qml` for the still), set as the
pack's `powerView`; its geometry is `services/lib/shatter.js`, tested by
`tests/tst_shatter.qml`, and the view by `tests/tst_shatterview.qml`. Hyprland
draws the pointer into any screen capture, so the menu hides the pointer
over itself for the moment the still is taken.

## The overview: the skyline (round 5)

SUPER+TAB opens a dusk city skyline instead of the focus view's strip. Each
workspace on the focused monitor is a building, left to right in number
order, with its live picture on a big screen on its face, like the displays
in Times Square. The buildings are comic city blocks: lit windows in a grid,
tall strips or ribbons, a shop front with a striped awning and the
workspace's number on a sign, and a water tower, an antenna or vents on
the roof. Each building's height and screen position are fixed by its
number, so workspace 2 is always the same building (making a workspace in
between renumbers the ones after it, and their buildings change with their
numbers). The spare empty workspace at the end is a steel frame going up
under a crane, with a blank screen. Webs join neighbouring roofs.

The selected building's screen has a yellow ring, a ticker under it names
its apps (`KITTY · ZEN`), and Spider-Man stands on the street in front of
it. Selecting another building, he jumps, fires a web up at the nearest
roof corner on the way, swings along the street and lands in front of it
(pressed again mid-swing, he swings on from the air). Four buildings fit
across a screen; with more, the skyline slides to keep the selected one in
view.

| Key / action | Does |
|---|---|
| ← / →, h / l, the wheel | select the building left / right |
| Tab / Shift+Tab | pick the next / previous window on it (wraps) |
| move the mouse over a window on the selected building | pick it (pointing never selects another building) |
| Shift+← / Shift+→ | move the picked window to the building left / right |
| Alt+← / Alt+→ | new workspace before / after the selected one, with the picked window |
| Enter, click a building | go there |
| click a window on a screen | go to it and focus it |
| drag a window onto another building / into the gap between two | move it there / new workspace there (a bar stands in the gap) |
| hold a dragged window near the left or right edge | the skyline slides along |
| Esc, or the open command again | close, back where you were |
| ↑ / ↓ | nothing (left free) |

Going somewhere zooms into that building's screen; a click on another
building swings him there as it zooms. The switch is asked for at once, as
in the plain overview, and the desktop swing ("The web swing") doesn't play
it a second time. Hyprland's own workspace slide still runs behind the
zoom. Reduce motion: no swing, no slide. Without built figures, there's no
Spider-Man; everything else works.

**How it's built:** the pack's `overviewView` is `Skyline.qml`, a layout for
the shared focus view (`docs/components/overview.md`, "A mode's own focus
view"): the keys, selection, drag and zoom are the overview's own.
`SkylineSky.qml` is the sky and the far city, `SkylineBuilding.qml` one
building (drawn on a canvas; its card is the overview's `WorkspaceCard`),
`SkylinePerch.qml` Spider-Man on the street. The geometry (buildings,
slide, hits, gaps, where the web goes, the jump and the swing) is `lib/skyline.js`,
tested by `tests/tst_skyline.qml`. Sizes are
first guesses, to tune.

## Window frames (round 6)

Application windows get a comic frame around Hyprland's 3 px border (the
red line inside still shows which window has focus):

- **Ink panel** (the default): black ink line, white page gutter, hard
  shadow down-right.
- **Brush**: a hand-inked line that swells and thins, with a broken outer
  line edged in white so it reads on dark wallpapers.
- **None**: just the borders.

Pick one in Settings → Look → Window frame (`modeFrames`). It goes on every
open window at once and is gone after leaving the mode. Fullscreen windows
have none (the plugin doesn't draw them).

**The plugin.** Frames are drawn by
[imgborders](https://codeberg.org/zacoons/imgborders), which Vesta doesn't
install. Without it, Settings still shows the row but nothing changes: the
mode keeps its plain red and black borders. The upstream plugin only reads
its settings when a window opens or Hyprland reloads, so open windows would
never get (or lose) a frame when the mode applies it live. Until that is
fixed upstream, use the patched copy in `~/Scripts/Others/imgborders`
(branch `vesta-live-config`): it also listens for live setting changes and
gives windows their space back when the frame is turned off.

```
hyprpm add ~/Scripts/Others/imgborders && hyprpm enable imgborders
```

Hyprland can't really unload a running plugin, so after replacing it log
out and back in.

**How it's built:** the mode lists its frames (`windowFrames` in
`ModePack.qml`: id, name, image, slice size, how far it sits under the window); `core/lib/windowframe.js`
turns the pick into Lua that `core/Hypr.qml` adds to the mode's own, run
only when the plugin is loaded. The images are original art drawn by
`art/frames/frames.py` (`uv run modes/spiderman/art/frames/frames.py`
redraws them); each is a 3×3 grid of slices whose edges repeat along the
window's sides. `tests/windowframes_test.sh` checks the committed PNGs are
what the script draws.

## Visits

Now and then (Settings → Look → Figure → *Visits*, 10 % a minute by
default, 0 turns them off) Spidey drops in over the focused screen: at a
random spot he drops out of the bar upside down on his web, the top of the
web stub in his frames stuck to the bar's bottom edge (or the screen's top
edge when the bar is at the bottom). He hangs and sways (2.5 s), his eyes go
wide and he waves, then he reels back up and is gone: 6.3 s in all, divided
by Motion speed. A workspace switch sends him up at once.

The moves are `modes/spiderman/visit/` (`VisitDrop`, `VisitHang`,
`VisitWave`, `VisitReelUp`; prefixed since `hang/` already has `Hang` and
`ReelUp`), on the Cosmic Invasion `hang` and `wave` frames. Luka's set has no
hanging frames, so with it he never visits and the row says so. When he
never comes, and the IPC call to force a visit: [visitor](../components/visitor.md).

## The lock screen

Spider-Man locks with [Darwan](https://github.com/mah3uz/darwan)'s
`spider-man` theme (in the Darwan fork): Pixel · Night City with the Cosmic
Invasion Spidey hanging upside down from the top edge, 80 % across, the top
of his web stub on the edge. At rest he sways and waves every 8–18 s; the
first key or mouse move sets off his spider-sense, a wrong password turns it
red and gives the scene a small nudge, and once the lock is showing,
pointing at him makes him wave. Switching back to Normal restores
`normalLockTheme`.

- **The suit follows the figure.** The pack's `lockSettings` sets
  `spider-man.suit` to the skin picked in Settings → Look while the figure is
  the Cosmic set (`default` when none is picked), and Vesta applies it on
  every change (`core/Hypr.qml`, `M.lockCommands`). With Luka the theme
  keeps its suit.
- **The frames aren't in either repo.** `install.sh` runs
  `modes/spiderman/lock-sprites.sh`, which finds the sheets the way the
  figure builder does (the folder holding `Web.png` under a path with
  "Marvel Cosmic Invasion" in `~/Pictures`) and runs
  `darwan sprites import spider-man <that folder> --skip-unchanged`. It asks
  for your password once, then not again until the sheets change; without
  the sheets or Darwan it says so and carries on. By hand: the same command,
  or *Import…* in Darwan's GUI / `i` in its TUI.
- **Better video.** The theme ships Night City's compressed clip; for the
  original, `darwan set spider-man.background "$HOME/Videos/Live wallpapers/night-city-pixel-moewalls-com.mp4"`.

## Entrances on webs

Three screens arrive on a web instead of Normal's fade (`entrance/`; the
choreography kinds `appgrid`, `picker` and `phone`):

- **App grid** (`Splash`): a red-and-yellow halftone burst grows from the
  centre, **THWIP!** pops (no sound: the grid opens too often), and the search field and icons slam in a little too
  big and tilted, overshoot and settle flat. Closing: they shrink and tilt
  away while the dim fades. Tab between the spotlight and the grid is a plain
  swap (Normal's fade), not a splash: the launcher tells the grid with the
  reason "swap" (`LauncherPanel.formReason`).
- **Wallpaper picker** (`NetIn`): a web net is shot across the screen from
  its centre (**THWIP!**) and the wallpapers spring in with it from small to
  full size; the net fades about 0.3 s after they land. Closing: the
  wallpapers shrink back toward the centre and fade. The same for every card
  style; the backdrop and the bars only fade.
- **Phone** (`PhoneYank`): a web shoots up from below the screen to the phone,
  small and far away, and yanks it at you; it tumbles on the way and rights
  itself as it arrives, then the web drops away (**THWIP!** as the web
  fires). Closing plays it backwards. Pinning and unpinning keep Normal's
  lift (reason "dock"), and for a screenshot or recording the phone goes at
  once (reason "shot"), so the shot doesn't wait (`PhonePanel.centreReason`).

All three share `WebEntrance`: the plain path for those reasons, and putting
the moved part back to rest if a mode switch or Reduce motion cuts an
entrance short. Like every choreography they follow the Motion speed and
don't play at all under Reduce motion. Keys work while they play.

## Sound

One sound: the **thwip** when a web fires. It plays on every web of a
keyboard workspace swing (quick presses too, so back-to-back switches each
get one) and on the picker and phone entrances above, never on the app
grid, closing, panels, popups or the OSD. An entrance thwip within 1.5 s of
the last thwip stays silent, so quickly reopening doesn't wear thin.

- **The clip isn't in the repo** (it belongs to its maker). Put it at
  `${XDG_DATA_HOME:-~/.local/share}/vesta/sounds/spiderman/thwip.ogg` (the
  pack's `sounds`); without it the mode is silent and nothing else changes.
- **Settings -> Look -> Sounds**: *Mode sounds* on/off and *Volume* (default
  50 %). It's also silent while the output is muted.
- Played with `pw-play` by `core/Sounds.qml` (see `docs/core.md`).

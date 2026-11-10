# Spider-Man mode, round 4: tethers, cobwebs, notification yanks

Part of the Spider-Man mode (`2026-11-09-spider-man-mode-design.md`, step 4 of
its build order). That spec's rules all still apply: input never waits for
animation, Reduce motion and Motion speed, components stay generic, art stays
local, live-test safety. This one says how panels, the OSD and notifications
**arrive, hang and leave** in Spider-Man mode.

Marked *(Claude's call)* = decided by Claude, not the user; the builder may
revisit those. Everything else the user decided (2026-11-10, with browser
mockups for the big panels).

## Why

The main spec's idea is that everything in this mode hangs off a web.
Round 3 put the little pixel Spider-Man into workspace switches; this round
brings him and his webs to the rest of the shell, so opening a panel feels
like part of the same comic.

## Goals

- Every panel, the OSD and every notification bubble arrives, hangs and
  leaves on webs, in the comic look.
- The little sprite Spider-Man from the swing (the same figure, skin and
  size settings) shows up for panels and urgent notifications.
- How often he shows up for panels is a setting, so the user can try "every
  time" and "now and then" and choose later.

## Non-goals

- **The wallpaper picker.** It's a full-screen overlay and gets its own
  theming later. It keeps its current animation for now.
- The power screen, app grid, phone and overview. They keep their current
  motion this round (the overview is round 5, the rest later)
  *(Claude's call)*.
- Decorative cobwebs that aren't holding anything. Cobwebs appear only where
  they hold a panel up.
- Sound (the main spec's thwip is a separate piece).
- New sprite art. Only frames already in the user's downloaded sets are used.

## Anti-goals

- A panel or bubble that can't be typed into, clicked or closed because an
  animation is still running.
- Spidey appearing over panel content in a way that hides what the user
  opened the panel to read. He passes through or sits at the edge.
- A panel that feels laggy. A short windup while Spidey drops in is fine
  (the user agreed it can wait, like the swing's ~300 ms run-in), but no
  longer than that, and the panel takes keys and clicks the moment it's
  asked for, before it's visibly in place *(Claude's call)*.

## The three kinds of thing

### Small panels: quick settings, menus, specials, OSD

(Today these are the surfaces of kind `panel` except Settings, Alt+Tab and
the wallpaper picker, plus `osd`; my guess is the spotlight joins them; see
"Left to the builder".)

- **Opening, with Spidey:** he drops in from the top of the screen, webs the
  panel and pulls it down with him as he leaves. The panel bounces into
  place. The panel may wait for him: his drop is a windup of about the
  swing's length (~300 ms) before it starts moving (user decided).
- **Placement:** panels that sit right under the bar today (quick settings,
  the notification history) move down a little in this mode, so a visible
  strand (about 24 px) holds them to the bar *(Claude's call)*.
- **While open:** it hangs from one strand running up to the top of the
  screen (the bar or screen edge).
- **Closing, with Spidey:** he, or just his hand, pops in at the top and
  yanks it back up by its strand.
- **When he doesn't show** (see the setting below): the strand alone shoots
  down, pulls the panel in with the same bounce, and reels it back up on
  close *(Claude's call)*.
- **OSD:** it sits near the bottom and updates many times in a row (holding
  a volume key). It hangs from a strand to the top like the rest, and Spidey
  never comes for it; updates just change the value *(Claude's call: a
  1000 px drop on every volume press would wear thin)*.
- **Webs always hang from the top of the screen**, even when the bar is at
  the bottom (`barPosition`), and Spidey always drops in from the top (user
  decided). Strands then run from the top edge, not the bar.

### Big panels

- **Centred panels (Settings):** they drop in and bounce into the middle,
  then hang from **two webs** running from their top corners to the left and
  right edges of the monitor, just under the bar (mockup "A").
- **Full-screen panels (system monitor):** in this mode they **fill the
  whole screen under the bar**, edge to edge (today the system monitor is an
  inset panel over a dim; the user chose "go full screen"). Small
  **cobwebs** in their two top corners stick them to the bar (mockup "S2").
  No dim is needed, as it covers everything; when it swings off, the desktop
  shows behind *(Claude's call)*.
- **Spidey with full-screen panels** (user decided): he falls in with the
  panel and shoots projectile webs at its two top corners; they burst on
  impact and form the cobwebs. (The Cosmic Invasion set has projectile
  frames, e.g. `PowerProjectileActive`.) He shows with the same chance as
  for small panels (see the setting) *(Claude's call)*; without him, the
  cobwebs just splat into place.
- **Closing either kind:** one web snaps, so the panel swings **down** on the
  other one (with gravity: the free side drops and swings past straight
  down, then settles), and then that web lets go and it falls off screen.
- Spidey doesn't appear for centred panels like Settings *(Claude's call:
  their two webs already do the work)*.

### Notifications (speech bubbles)

- **Arriving:** each bubble is shot down on a strand.
- **Clicked** (left: opens the app, right: dismisses; both as today): the
  bubble does the **flick**. Its web stretches and snaps, and it flies off.
  The click does its job at once; the flick is only the exit. **No dragging**:
  the main spec's grab-and-flick gesture is replaced by this (the user: "I
  just click, it goes through the flick animation").
- **Timing out:** a quieter exit, the web reels it back up.
- **Other exits** *(Claude's call)*: the app closing it → the quiet
  reel-up; replaced or updated in place → no exit, the bubble just changes;
  "clear all" → every bubble on screen flicks; do-not-disturb → unchanged
  (new bubbles don't appear). The choreography learns *why* a bubble left
  (today it only gets `shown`).
- **Urgent notifications:** Spidey stays attached to the bubble, on its
  right or left side, for as long as it's shown. When it leaves, he goes
  with it *(Claude's call)*.

## The setting

- Settings → Look, next to the switch-animation rows: the **chance** Spidey
  appears when a panel opens, a number from 0 to 1 (0 never, 1 every time;
  user decided). Default 1, so the user sees him while testing
  *(Claude's call)*. It covers small panels and full-screen panels.
- Urgent notifications always show him (when a figure is built).
- No figure built (fresh install): everything still happens with webs alone,
  like the swing.

## Constraints

- **Windows are only as big as their panels today.** Spidey, the strands to
  the top edge and the webs to the screen sides draw outside those windows.
  The strand and the panel must never visibly drift apart, so they should
  be drawn in the **same window**. *Claude's suggestion:* do what
  `Popups.qml` already does (a full-screen window whose input mask is just
  the panel), not a separate shared layer, since two layer surfaces commit
  frames independently and sit on different layers (Settings is on Top,
  the system monitor and quick settings on Overlay). The builder decides.
- **A mode can change where and how big a surface is**, not only how it's
  drawn and moves: the system monitor fills the screen and small panels
  drop below the bar in Spider-Man mode. That's a new seam, like `frames`
  and `choreographies`, with Normal's placement as the fallback.
- **Reuse the round-3 sprite engine** (`SpriteMove` moves, `SpriteFigure`,
  `SpriteStrip`, `SpriteSource`, the figure/skin/size settings). New moves
  are new files. Iron Man must be able to reuse the same machinery later.
- **Through the existing seams:** panels already appear through
  `ModeSurface` + a mode `Choreography` per kind. Settings, quick settings,
  the specials menus, Alt+Tab and the wallpaper picker all share the kind
  `panel` today, but they now need different behaviour, so the builder
  splits the kinds (the components keep no `if spider-man` branches, and
  Normal keeps today's look for every new kind).
- **Exits outlive the window's "closed" state:** `Linger` already keeps a
  window mapped for an exit; the swing-off and flick are longer than today's
  exits, and the window must not take the keyboard or clicks while it plays
  out.
- **Reduce motion:** none of this plays; panels and bubbles appear and go
  instantly in the comic look. **Motion speed** scales all of it.
- **Multi-monitor:** everything plays on the monitor the panel or bubble is
  on.

## Left to the builder

- Exact timings, bounce, and which sprite frames he uses: the drop
  (Jumpfall?), the web pull, clinging to an urgent bubble (Webswing,
  Spidersense, or a turned Idle). Frames come from the existing sets; the
  sets' descriptions (`packs.json`) gain whatever roles are needed.
- The spotlight and the notification history panel count as small panels,
  and Alt+Tab gets a strand only, no Spidey, since it's held and repeated
  *(Claude's calls)*.
- How the flick looks in detail (stretch, snap, the direction it flies).

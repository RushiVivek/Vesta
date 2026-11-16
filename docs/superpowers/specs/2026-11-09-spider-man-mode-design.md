# Spider-Man mode: design

Stage 3 of the multi-mode shell (`2026-10-23-multimode-shell-design.md`). This
document covers the first themed mode in full, plus the two pieces every later
mode will reuse: **restyling everything on screen** and **mode wallpaper
profiles**.

Marked *(Claude's call)* = decided by Claude, not the user; the builder may
revisit those. Everything else the user decided.

## Why

Vesta's modes should change how the desktop *feels*, not just its colours.
Spider-Man is the first one, so it also proves the machinery for the others.
The user's bar: **"Everything should fit in. Not a single piece should feel out
of place."** A mode that leaves one Normal-looking panel, border or cursor has
failed, even if everything else works.

Main focus: **visuals and motion**. Sound is second.

## Goals

- When Spider-Man mode is on, everything on screen matches one look: every
  Vesta part, plus kitty, GTK apps and yazi colours, Hyprland borders and
  animations, the cursor and the wallpaper.
- Switching back to Normal restores the user's own wallpaper and colours
  exactly, with nothing left over from the mode.
- It stays a desktop the user can work in all day.

## Non-goals

- **The lock screen (Darwan).** The user chose to leave it for later.
  `lockTheme` stays `""` for this mode.
- **The SDDM login screen.** It's out of scope, as the main spec says.
- **Shipping the swing's sprite art.** The figures come from game sprite
  sheets the user downloaded; they stay on the user's machine (see "Workspace
  switch").
- **The other modes.** But the seams built here must not be Spider-Man-shaped
  (see Constraints).

## Anti-goals (a failure even if it works)

- Any piece still looking like Normal while the mode is on.
- Animations blocking input. This is the main spec's rule: typing, scrolling
  lists, dragging sliders and rapid repeats stay instant.
- A look so loud it can't be worked in. Content (text, lists, the terminal)
  stays easy to read; the comic style lives in frames, titles and motion.
- Copyrighted art in the git repo.

## The look: comic first (user picked it from mockups)

The user compared "game first" (dark glass, thin realistic webs) with "comic
first" and chose **comic first**. The mockup the user liked:
`.superpowers/brainstorm/2771228-1794171254/content/look.html` (option B).

- **Colours:** flat comic red and blue, black ink, white, and yellow for
  "active" (current workspace, highlights). The mockup used red `#c8102e`, blue
  `#1c3f94`, ink `#0b0b0f`, yellow `#ffd23f` and white `#f2f2f2`. The exact
  values are the builder's to tune; the palette is **fixed**, not taken from the
  wallpaper.
- **Shapes:**
  - thick black ink outlines (about 3 px)
  - hard offset drop shadows instead of soft blur
  - halftone dot fills on panel backgrounds
  - square or slightly skewed corners, not Normal's soft rounded ones
- **Lettering:**
  - **Titles** use comic lettering. The mockup used Bangers (SIL Open Font
    License).
  - **Body text** stays a plain readable font *(Claude's call)*. A comic font
    on every label would get tiring.
- **Comic touches:**
  - **Notifications are speech bubbles.**
  - Sound-effect words (**THWIP!**) pop up for a moment on big actions only
    *(Claude's call: firing a web, opening Settings, yanking a notification
    away; never on small or repeated things)*.
- **Webs** are drawn in ink: a white strand with a black outline. They keep the
  braided texture from the approved swing spike.
- **The wallpapers** are game or film style, so the result is a realistic city
  behind comic panels.

## Behaviour: "everything hangs off a web"

This comes from the main spec. Anything that moves is held by a web. A strand
shoots from an anchor and pulls the thing into place with a springy overshoot.
On leaving, the web snaps or reels it back out. The exceptions above stay
instant.

### Workspace switch (side-scroller figure; user picked it from mockups 2026-11-09)

The first-person arm from the spike was built (round 3) and then replaced: the
user compared it with a small side-scrolling Spider-Man in browser mockups and
chose the side-scroller ("forget option A").

- **What you see** (keyboard switch Vesta leads):
  - A small pixel-art Spider-Man runs in along the bottom of the switching
    monitor toward the side you're going (~300 ms), jumps and fires a web at
    the top of the incoming workspace's edge (the seam), with a **THWIP!**
    (~70 ms). That's the windup; the switch is dispatched at its end.
  - Hyprland slides on the existing curve (`[0.5, 0, 0.3, 1.12]`, 500 ms).
    He swings under the moving seam like a pendulum, reeling in so the arc
    rises; his feet never go below the bottom of the screen.
  - At halfway he lets go: the web snaps back and its splat on the seam
    dissolves. He flies, flips and **lands as the switch ends**, holds the
    landing a moment (~300 ms) and **disappears** (~200 ms fade). He doesn't
    run off.
- **Webs are the sprite set's own web art** (a tile repeated along the line,
  plus the set's splat and its dissolve where it has them), not a drawn line.
- **Quick presses** (a press while he's still out):
  - the opposite direction: he fires a new web from wherever he is and
    swings straight back, continuously;
  - the same direction: he fires the next web and keeps going.
  - No windup and no THWIP for these; the switch goes at once. The
    workspaces keep sliding from wherever they were.
- **Switches Vesta didn't start** (SUPER+wheel, swipe, the overview, other
  tools) show him already swinging, from mid-air, with the same let-go and
  landing.
- **Figure sets** (a setting, live): **Marvel Cosmic Invasion** (default; its
  palette skins: Default, Red, Orange, Yellow, Rivals, Black Suit, Negative,
  Electroproof, Iron Spidey) and **Luka** (a chibi pixel sheet; its alternate
  palettes as skins). Size is a setting: 1×, 1.5×, 2× (1× ≈ 130 px tall
  standing).
- **The art stays local.** The sheets are the user's downloads; the repo holds
  only each set's description (which frames run, shoot, swing, flip, land,
  stand; the web tile, splat and dissolve) and the script that turns the
  downloads into ready frames in a local folder. **Without that folder** the
  swing still plays with the web alone (no figure), so a fresh install from
  GitHub works.
- **Binds, timing, multi-monitor, Reduce motion, Motion speed:** unchanged
  from round 3 (Vesta leads keyboard switches through rerouted binds; only the
  switching monitor shows it; Reduce motion turns it off; durations divide by
  Motion speed).
- Mockups: `scratchpad` HTML mock 3 (not kept); sprite sheets in
  `~/Pictures` (Cosmic Invasion folder, Luka "Custom _ Edited" sheet).

### Each part of Vesta

Every Vesta component appears through `ModeSurface` kinds (`bar`, `panel`,
`popup`, `osd`, `overview`, `power`, `spotlight`, `appgrid`, `sysmon`, `phone`).
Spider-Man must define the look and the motion for **every** kind, so nothing
falls back to Normal's look.

| Part | Spider-Man version |
|---|---|
| **Bar** | Red with a black ink bottom edge. Workspace pills are skewed comic blocks, and the current one is yellow. Comic lettering for the clock *(Claude's call)*. The Vesta icon takes the mode's accent (already built). |
| **Small panels** (quick settings, menus) | Hang from a single strand to the bar or screen edge while open. They land with a gentle sway, then go still; on close the web reels them back. The panel itself is the comic frame: halftone fill, ink outline, a red title strip in comic lettering, hard shadow. |
| **Big panels** (Settings, system monitor, wallpaper picker) | **Pinned into a corner cobweb** while open. Decorative cobwebs sit at corners and edges, never over content. |
| **Notifications** | Speech bubbles. To dismiss one, grab it and flick it: the web stretches and snaps, and it flies off. A weak flick springs it back *(main spec guess, kept)*. |
| **OSD** (volume, brightness) | Builder's call, within the look: comic frame, held by a strand. |
| **Overview** | The **focus view** (today a vertical strip of one monitor's workspaces) is **completely replaced** by a new layout: a wide city skyline where each workspace is a rooftop, joined by web strands, and you swing to the one you pick. The **grid view stays as it is** (same layout, dressed in the comic look). Alt+Tab keeps its layout and is dressed the same way *(Claude's call; not discussed)*. Whether windows show as live previews on the rooftops or as icons is the builder's call; the overview's existing keys and drags should keep working where they still make sense. |
| **Launcher** (spotlight, app grid) | Builder's call, within the look. *(Claude's suggestion: the spotlight is shot down on a strand; the app grid opens like a comic splash page with a halftone burst and THWIP!)* |
| **Power screen** | The broken screen: see `2026-11-16-spiderman-power-design.md`. |
| **Phone** | Spidey webs it over (main spec). |
| **Specials** (scratchpad menu, layout picker) | Same as small panels. |

The look of each part should come from the mode, not from the components (see
Constraints).

### Sound

There's a subtle "thwip" when a web fires. Sound files come from an untracked
local folder, the same rule as art. With no files the mode is silent and nothing
else changes *(Claude's call)*.

**Mute and volume:** there's no mode-sounds setting yet. `docs/components/settings.md`
lists "Mode sounds (mute and volume)" as deferred until Vesta plays sounds, and
this mode is when it starts. So this work adds that setting: a Settings key plus
the row in the Settings window. It's off-able in one click, and mode sounds also
stay silent while the system output is muted *(Claude's call)*.

## Everything outside Vesta

| Piece | Spider-Man version |
|---|---|
| **Wallpaper** | From the mode's wallpaper profile (below). |
| **kitty, GTK, yazi** | The mode's fixed palette, through the user's matugen templates. Apps only take colours, so they get a calmer version: dark navy background, red and yellow accents, readable text *(Claude's call)*. |
| **Hyprland borders** | Comic panel frames. Prefer the **imgborders** plugin (https://codeberg.org/zacoons/imgborders: 9-slice PNG borders, user suggested it). It isn't installed, and older plugins fail to build on Hyprland 0.57, so: use it if it builds and loads on 0.57; otherwise fall back to Hyprland's own thick black and red borders. Either way, applied live by the mode, and it must be gone after leaving the mode. |
| **Hyprland animations** | The workspace curve above. Window open and close animations are the builder's call, within "hangs off a web". |
| **Cursor** | An original red and black inked cursor theme, drawn for Vesta, so it can live in the repo *(Claude's call)*. It's built as both a hyprcursor and an XCursor theme. It's set in Hyprland (`hyprctl setcursor`) **and** for GTK and Xwayland apps (the gsettings `cursor-theme`), since apps draw their own cursor and a Catppuccin one there would look left over *(Claude's call)*. The user's previous gsettings value is saved before the change and put back after, including after a crash mid-mode. The user's own cursor is `catppuccin-mocha-mauve-cursors`, set by environment variables in their Hyprland config. |
| **Lock screen** | Not touched (non-goal). |

## Mode wallpaper profiles (user decided)

- The wallpaper picker already has **profiles** (a name and a folder). Every
  themed mode, not Normal, adds its own profile holding that mode's wallpapers.
- **Entering a mode:**
  - The picker opens on that mode's profile by default.
  - The wallpaper becomes the one last used in that mode.
  - The very first time, it's the mode's default. For Spider-Man that's the
    dusk skyline, `wallhaven-21z7w6.jpg`.
- **In a mode you can still set any wallpaper**, including from Default or
  another profile, and the mode's colours stay. Setting a wallpaper in a mode
  must **not** regenerate colours from that image.
- **Leaving the mode** puts back the user's own last Normal wallpaper and its
  colours.
- **Where the files live:** the wallpapers are copyrighted, so they stay out of
  the repo. Spider-Man's folder is `~/Pictures/vesta-modes/spider-man`
  *(Claude's call; outside the Default folder so they don't mix)*.
  - Claude has already added 9 from Wallhaven, and the user will add more.
  - The mode's profile points there. If the folder is missing or empty, the
    mode keeps the current wallpaper and still applies its colours.
- **Picker look:** in a mode, the picker itself is dressed in the mode's look,
  like every other big panel.
- **A mode profile is virtual** *(Claude's call)*.
  - The mode pack declares it: its name, folder and default wallpaper. It is
    not written into the user's `wallpaper.json`.
  - It shows in the picker's profile list in every mode, so the user can browse
    it from Normal too. It can't be renamed, removed or re-pointed there.
  - Favourites and Keep (copying a wallpaper into the profile) work as in any
    profile.
  - This keeps the user's own profiles untouched and needs no rename or removal
    handling.
- **Setting a mode wallpaper uses the normal set path minus matugen**
  *(Claude's call)*.
  - It goes through the user's `wallpaperCommand`, and it updates
    `~/.cache/current_wallpaper` and its source link, so other tools see what's
    really on screen.
  - The user's last **Normal** wallpaper is remembered separately, kept on
    disk. Leaving the mode, or starting up after a crash, uses it to restore.

## Constraints

- **Hyprland config ownership:** the shell never edits `~/.config/hypr`.
  Everything is applied live with `hyprctl eval` and reverted with
  `hyprctl reload`. It's re-applied on `configreloaded`, as `core/Hypr.qml`
  already does.
- **Restoring Normal must be exact:** wallpaper, the palette files for
  kitty/GTK/yazi/Hyprland colours, cursor, binds, borders and plugins. That
  includes after a crash or restart mid-mode, the way `applied.lua` handles it
  today.
- **The modes are data, the components stay generic.** The main spec says
  "switching mode changes no component code". Today a mode can change colours
  (`colors`) and motion (`choreographies`) but not *how a surface is drawn*:
  outlines, halftone, title strip, speech-bubble shape, cobwebs.
  - The builder adds a seam for that in the `ModeSurface` / `ModeDef` layer.
    Normal's version is today's look, and it falls back to Normal like
    everything else.
  - Components should not grow `if (mode === "spider-man")` branches.
  - The seam must also suit the later modes: Sekiro's shoji, Iron Man's HUD
    brackets, Percy Jackson's water.
  - **A mode can also replace a whole view**, not just decorate it: Spider-Man
    replaces the overview's focus view with the skyline. Every mode in the main
    spec has its own overview, so this is a general seam: a mode may supply its
    own view for a component, falling back to Normal's.
    - The logic stays in the component and its services; the mode supplies only
      the drawing. Which workspaces exist, focusing, moving windows and keys
      all stay shared.
- **Palette roles:** today's `Theme` has 8 roles (`core/lib/palette.js`). The
  comic look needs at least ink and a second accent (yellow) too. The builder
  decides how a mode adds roles without breaking Normal's palettes.
- **The mode may rewrite `~/.config/hypr/colors.lua` through matugen**
  *(Claude's call)*.
  - The user's own matugen config has a template that writes that file, and
    their `hyprland.lua` loads it.
  - Normal already causes that write on every wallpaper change, so the mode
    running the same templates with its own palette isn't Vesta editing
    Hyprland config; it's the user's pipeline.
  - Restoring means re-running matugen on the user's Normal wallpaper (or their
    fixed Normal palette).
  - Vesta still never writes any file in `~/.config/hypr` directly.
- **Fixed palette through matugen:** today matugen only runs `matugen image
  <wallpaper>`. The mode needs its *fixed* colours written through the same
  templates, so kitty, GTK, yazi and Hyprland colours match. Matugen is 4.2.0
  here.
  - It isn't settled whether it can take exact colours (a JSON or colour
    import) or only a seed colour.
  - If only a seed colour, the builder writes those files from the mode's
    palette another way, still through the user's templates where possible.
  - In both cases, verify on this machine first.
- **Input never waits for animation** (main spec Choreography rules).
- **Reduce motion** (existing setting) turns off the swing, sways and pops; the
  look stays.
- **Code readability** (main spec): small files with one job each, and comments
  explaining *why*.
- **Art:**
  - Anything that moves or stretches (webs, cobwebs, the arm) is vector or
    drawn in code.
  - Raster art is pre-rendered with `rsvg-convert` where Qt SVG lacks a
    feature (patterns, filters).
  - Copyrighted images stay in untracked local folders.
- **Live-test safety:** the user's rules in project memory. Never two
  `qs -c vesta` instances. Check the lock screen and window focus before any
  injected keys.

## Left to the builder

- Exact colour values, the stroke and shadow sizes, the halftone dot size.
- Which kinds get which entrance (shot down on a strand, swung in from the
  side, and so on), as long as every kind has one in the web style.
- How the surface-drawing seam and the extra palette roles are shaped.
- Window open and close animations.
- OSD, launcher and power screen designs, within the look.
- Whether sound-effect words also appear anywhere else.
- How the work is split into plans. It's big. A sensible order *(Claude's
  suggestion)*:
  1. the mode switch plumbing: palette, matugen, wallpaper profiles, cursor,
     restore
  2. the surface seam and the comic look on every part
  3. the swing
  4. tethers, cobwebs and notification yanks
  5. the overview rooftops
  6. imgborders

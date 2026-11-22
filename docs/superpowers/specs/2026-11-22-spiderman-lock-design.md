# Spider-Man lock screen — design

Date: 2026-11-22. Status: approved look; reviewed by a builder check.

## Intent

In Spider-Man mode everything on screen must look Spider-Man (the theming rule agreed 2026-11-08), and the lock
screen is the last part still showing Normal's look. This adds a Spider-Man Darwan theme and makes the mode switch
to it.

The look is a pixel-art lock in the style of Darwan's Pixel themes. A moving pixel city at night fills the screen,
the text stays small and quiet, and the real Cosmic Invasion Spider-Man sprite hangs upside-down from the top edge,
reacting to you.

Mockups the user approved: `.superpowers/brainstorm/367650-1795282123/content/lock-night-v2.html`. That folder is
gitignored and only on the user's machine.

## Goals

- A Darwan theme, `spider-man`, in the user's Darwan fork (`~/Scripts/Others/darwan/themes/spider-man`).
- Spider-Man mode sets `lockTheme: "spider-man"`. Switching back to Normal restores the user's own lock theme, and that
  plumbing already exists (`core/Hypr.qml` `applyLockTheme`).
- Spidey's frames are never committed. Darwan gets a **sprite import** modelled on its font import, and Vesta's
  installer runs it.
- The theme's suit follows the Spidey skin chosen in Vesta (Settings → Look).

## Non-goals

- A Spider-Man **login** (SDDM) screen. The user doesn't want one. The import copies into the theme folder anyway, so
  it would work there, but nothing is built or tested for SDDM beyond Darwan's normal `darwan check`.
- Hosting the sprite sheets somewhere Vesta's installer can download them from. That's a separate follow-up project.
  Today both Vesta's builder and this import read the sheets the user downloaded into `~/Pictures`.
- Changing Vesta's sprite engine. The theme can't import Vesta's code (Darwan themes must not import Quickshell or
  anything outside the theme), so it carries its own small hang/wave player.

## Anti-goals

- A loud, chunky arcade UI. The first mock did that and the user preferred Darwan's quiet pixel style.
- An aggressive screen shake. The user asked for it to be gentle: a small nudge of a few pixels, briefly, not a rattle.
- A web strand drawn in addition to the one inside the sprite. He hangs by the web stub in his own frames, pinned at
  the screen's top edge.
- A theme that breaks or looks wrong without the sprites. Without them it is a plain Night City lock.

## Approaches considered (for getting the frames into the theme)

1. **A sprite requirement beside the font requirement (chosen).** `darwan.toml` lists the frames the theme needs. The
   user imports the downloaded folder with `darwan sprites import spider-man <folder>`, an *Import…* button in the GUI
   or a key in the TUI. Darwan's helper copies only those PNGs into the theme folder. Until then the theme runs without
   Spidey and `darwan check` names what is missing. The user's own words: "like how it asks to give fonts, ask to give
   the sprites location". Vesta's `install.sh` runs the import for them.
2. A general "assets" import with fonts as one kind. It's tidier if more themes ever need it, but it rewrites a working
   font path for one user. Not chosen.
3. A file/path option that points at the folder, with nothing copied. It's the smallest change, but it doesn't work
   where the home folder can't be read, and it isn't how fonts work. Not chosen.

## The screen (as approved)

Scene: Night City (the MoeWalls "Night City Pixel" loop, the same scene as Darwan's Pixel · Night City).

- **Background video.** The theme's `bg.mp4` in the repo is the same compressed file Pixel · Night City ships. Git
  stores identical files once, so it adds nothing. On the user's machine, the theme's background is set through
  Darwan's per-theme background setting to the original 4K file, `~/Videos/Live wallpapers/night-city-pixel-moewalls-com.mp4`.
  The user asked for this, and Darwan's README already recommends originals for quality. This is a one-time machine
  setting, not code. The README credits row names MoeWalls as the source, like the other themes.
- **Font:** Pixelify Sans Bold, bundled like every Pixel theme.
- **Clock:** large, top-left, in two colours. The hours are white, with a thin red divider, then the minutes in red
  (`#ff3b4e`). Below it, a small, widely letter-spaced date in pale blue. It follows Darwan's clock and date format
  settings.
- **Login:** low and centred. The user name is in spaced capitals, above a password line with a red underline and a
  small, spaced hint line under it ("PRESS ANY KEY", "ENTER TO UNLOCK", "WRONG PASSWORD").
- **Spidey:** at about 80% across, hanging upside-down from the top edge. The top of his web stub (each frame's `tx`
  point, see below) is pinned at y = 0. He is about 27% of the screen height. The frames are drawn pixel-sharp (no
  smoothing).

### What happens

| State | Spidey | Rest of the screen |
|---|---|---|
| Ambient / resting (Darwan's screensaver look) | Hangs and sways: the 12 `Selectscreenstart` frames looped at 90 ms each, each pinned by its web-top point. Every 8–18 s (random) he waves once: the 12 `Selectscreen` frames over 1.2 s, then back to hanging. Same as Vesta's Visitor. | Widgets hidden (Darwan's `Ambient` rules). |
| Pointer over him (revealed, and under SDDM) | He waves (the same one-off wave). Hovering doesn't restart a wave already playing. | — |
| First key, click or mouse movement (reveal) | Spider-sense: the game's `Spidersense` flash, flipped to sit round his upside-down head, blinking on alternate frames for about 0.9 s. Then he goes back to hanging. | Widgets fade in, and the hint becomes "ENTER TO UNLOCK". |
| Typing | Hangs and sways. | Masked password. |
| Wrong password | The spider-sense flash tinted red for about 0.9 s. | A gentle shake of the scene, not Spidey, and the hint reads "WRONG PASSWORD" for about 1.6 s. The mock shook ±4 px every 45 ms for 0.9 s; the user found that too aggressive, so go smaller and shorter (around ±2 px, about 0.4 s). |

**Hover while resting (user decided 2026-11-22).** While ambient, Darwan's input gate (`plugin/inputgate.cpp`)
swallows mouse movement, and any real movement reveals the lock (or, for the saver over the desktop, ends it). So
hover-to-wave works only once revealed. At rest, a mouse move reveals with the spider-sense flash like a key does.
Darwan's shared input handling is **not** changed for this.

**Matching the mock.** The approved mock (`lock-night-v2.html`, with the `SenseHang_*`/`SenseRed_*` images beside it)
is the reference. Spidey is the cropped frames at 27% of screen height for a 91 px frame, with the web top pinned at
80% across and y = 0. Spider-sense uses a still hanging pose with the flipped flash around his head, blinking against
the bare frame. The mock's CSS still defines a strand element (`#st`), but it is unused; draw no strand.
| Unlock | Builder's call within what Darwan allows (see below). | — |

## Sprites

Source: the user's Spriters Resource download, `~/Pictures/PC _ Computer - Marvel Cosmic Invasion - Playable Characters
- Spider-Man/Marvel Cosmic Invasion/Spider-Man/`. It has nine suit folders, `01 [Default]` … `09 [Gold - Iron Spidey]`,
and `00 [Placeholder]` is skipped. Vesta's `modes/spiderman/sprites/build.py` already reads this layout; reuse its rules
for which folders count as suits and how suits are named and given ids.

The raw frames are 256×256 and share one canvas, so the sway is already in them. Pinning each frame's web-top point is
what keeps it. Vesta's built frames are cropped and store that point as `tx`. The theme may use raw frames (simplest:
draw them all at the same place) or cropped ones plus offsets. That's the builder's call, but the result must match the
approved mock: he sways around a fixed web top.

Frames needed per suit:

- `Selectscreenstart_00` … `_11` (hang)
- `Selectscreen_00` … `_11` (wave)
- `Spidersense_00_02_04_06_08` (the flash; its sibling `_01_03_…` is the empty blink frame and isn't needed)

The mock placed the flash flipped vertically, about 130 px lower on the 256 canvas, around his head.

## Darwan changes (fork)

1. **Manifest:** a sprite requirement in `darwan.toml`, next to `[[font]]`. It records the frame names needed per
   suit, the folder layout it expects, the licence and source text, and the URL (the Spriters Resource page). Keep
   `deny_unknown_fields`.
2. **Helper:** a `sprites-import` command beside `font-import`. It copies only the listed PNGs into
   `themes/<id>/sprites/<suit-id>/`. Checks to match `import_font`: the theme must declare sprites; PNG magic and a
   size cap per file; no symlinks; names only from the manifest list; suit ids slugged. It runs through `pkexec` like
   the other helper commands. Re-importing replaces what is there.
3. **CLI:** `darwan sprites import <theme> <folder>`, plus whatever `darwan check` and `doctor` need to report missing
   sprites the way they report missing fonts. Add GUI *Import…* and a TUI key to match fonts.
4. **Theme `spider-man`:** `Main.qml`, `theme.conf`, `metadata.desktop`, `darwan.toml` (family Pixel, `background =
   "video"`, supports clock/date format, background, colours, fonts, motion), `font/PixelifySans-Bold.ttf`, `bg.mp4`,
   and `preview.jpg` plus `preview.webp`, made with Darwan's usual tools. Options:
   - `suit`: an enum of the nine suits, default `default`. It only lists suits; if the chosen one wasn't imported, fall
     back to any imported suit, then to none.
5. **Theme rules from `docs/theme-contract.md` that bind here:** use the kit's `Ambient`, and hide widgets with opacity
   while keeping the password field focused. **No always-running Timer under 100 ms.** The 90 ms frame step must come
   from a native animation (`NumberAnimation` on a frame index, or `FrameAnimation`), not a Timer. Keep the theme to
   what the contract lists. In checkout mode, sprites can be dropped into the theme's `sprites/` folder by hand, as
   fonts can.
6. **README:** a "Sprites" note beside "Fonts": why they can't be bundled, where to get them, and the import command.
   Add an Acknowledgements row.

## Vesta changes

1. `modes/spiderman/ModePack.qml`: `lockTheme: "spider-man"`.
2. **Suit sync:** when Spider-Man is the current mode and Darwan is present, run `darwan set spider-man.suit <id>`
   when the mode is applied and whenever `Settings.switchSkin` changes, with `Settings.switchFigure` as `cosmic`. If
   the figure isn't the Cosmic pack (e.g. Luka), keep the theme's current suit. Use the same "Darwan may be missing,
   failures logged not fatal" handling as `applyLockTheme`. Suit ids are the same slugs `build.py` makes (`default`,
   `black-suit`, …).
3. **`install.sh`:** when the Spider-Man mode is installed and `darwan` is on PATH, find the sheets the way `build.py`
   does (the folder holding `Web.png` under a path containing "Marvel Cosmic Invasion", in `~/Pictures`) and run
   `darwan sprites import spider-man <that Spider-Man folder>`. Skip it quietly when the sheets aren't found, the theme
   isn't installed, or the sprites are already imported and unchanged, so reinstalls don't ask for a password every
   time. Print one line saying what happened.
4. **Docs:** add the lock to `docs/modes/spiderman.md`.

## Constraints

- Darwan themes run in three hosts (lockscreen, SDDM, previews) and may rely only on the theme contract.
- The video plays through Darwan's mpv path. A hidden `VideoOutput` pauses.
- The theme must not break existing themes or the font import. The Darwan fork's tests (`cargo test`, `darwan check`
  on all themes) must pass.
- Vesta: full `scripts/test.sh` passes. Vesta's `lockTheme` plumbing is not reworked.
- Commits in both repos follow the user's rules: review the staged diff before committing, merge with `--no-ff`.

## Installed Darwan

`/usr/bin/darwan` is the fork, 0.6.2, built and installed with `just install` from the fork's HEAD (2026-11-21). The
helper writes into `/usr/share/darwan/themes/<id>`. A `pacman -U` upgrade leaves files it doesn't own there, as it does
for imported fonts. So the new theme and command reach the machine through `just install` after the fork changes are
merged.

## Left to the builder

- Raw 256×256 frames or cropped frames plus offsets (see Sprites).
- **Unlock.** The lockscreen exits 100 ms after a successful login, or 500 ms with a "windup". Clockwork animates
  *before* calling login. A quick reel-up during the windup is welcome if the host allows it cleanly; otherwise no exit
  animation.
- The exact hover hit area (his visible body), the shake distance and time within "gentle", and the fade timings.
- How the GUI and TUI show the sprite import, matching how they show fonts.
- How the files reach the helper. Font import sends one file over stdin; sprites are about 25 files for each of nine
  suits (an archive over stdin, one call per file, or a path the helper reads itself are all fine, as long as the
  helper's checks hold).

## My calls (not discussed with the user)

- Theme id `spider-man` (the user typed `darwan sprites import spider-man`), family Pixel.
- The repo copy of `bg.mp4` is Darwan's existing compressed Night City. The user's 4K original is set per machine.
- The suit is a theme option synced by Vesta, not a second lock theme per suit.
- `install.sh` imports only when something changed, to avoid a password prompt on every reinstall.

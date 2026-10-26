# Wallpaper picker — design

*Date: 2026-10-26. Vesta stage 1. Replaces `~/.config/qs-wallpaperpicker`
(a swatch-deck picker taken from another rice). User-decided unless marked
"Claude's call".*

## Intent

The user browses wallpapers often: flipping through ones they like and
searching Wallhaven for new ones. Today's picker already does that well,
but they don't like its look and feel and want it easier to use. They also
want two things it can't do:

- **Profiles:** today there is one folder for everything. The user wants a
  keeper collection (Default) kept apart from a playground for trying
  wallpapers for fun, with more profiles possible.
- **More sources:** browse and download from GitHub wallpaper repos, not
  just Wallhaven.

A side effect matters too: Vesta's "Wallpaper" colours (Normal mode) have
never worked, because nothing writes Vesta's wallpaper palette. That gets
fixed here, and in a way that doesn't depend on this picker.

Success: SUPER+W opens a picker the user enjoys flipping through. They
can browse their folder, Wallhaven or a GitHub repo in any profile, set a
wallpaper, and copy one they like into another profile. Their desktop and
Vesta recolour to match.

## Goals

New component **`wallpaper`** (`components/wallpaper/`), installable on its
own like every component. It keeps its **own settings file**
(`~/.config/vesta/wallpaper.json`) and its **own settings view**, because
the user wants every component installable without the others.

### Look

- Opens over the whole screen on the focused monitor, taking the keyboard
  exclusively while open (so the letter keys always reach it)
  *(Claude's call)*.
- The background **live-previews** the wallpaper in the middle, dimmed a
  little so the controls stay readable. The picker draws this preview
  itself as its own full-screen backdrop. It never calls the wallpaper
  command while browsing, so closing without Set leaves the real wallpaper
  untouched *(Claude's call)*. Animated GIF/WebP animate in the middle
  preview; videos show a still frame there.
- **Top:** the profile switch (`Default ▾`), the source tabs (Folder,
  Favourites, Wallhaven, GitHub), search, and a gear (settings).
- **Bottom:** the wallpaper's name and size, a heart (favourite), the
  **fit** dropdown (below), **Keep** (copy to another profile) and **Set**.

- **Middle:** the previews, in one of five **styles** (a setting, default
  **Flat** *(Claude's call)*):
  - **Flat:** a big preview in the middle, neighbours shrinking and fading
    to the sides.
  - **Cover flow:** neighbours turned away in 3D like album covers.
  - **Arc:** cards on a gentle curve, the middle one lifted and largest.
  - **Deck:** the middle card on top, the next ones stacked and fanned
    behind it.
  - **Slices:** tall slanted strips side by side, each showing part of a
    wallpaper (/part/part/part/). The middle slice opens wide to show its
    whole wallpaper.
- **Previews always show the whole image** (user-decided): the cards in
  every style, the opened middle slice and the mini strip scale each
  wallpaper to fit inside them, never cropping it, so a portrait or
  ultra-wide image looks like itself. Only the narrow side slices in Slices
  show part of a wallpaper, which is that style's point. The full-screen
  backdrop behind is different: it shows the chosen **Fit**.
- **Mini strip:** a separate on/off setting (default on *(Claude's call)*)
  that works with every style. It's a row of tiny previews under the main
  ones showing where you are in the list; click one to jump there. For
  Wallhaven, "the list" is what's loaded so far (as are Home/End and R)
  *(Claude's call)*. A long list scrolls the strip to keep the current one
  in view.
- The approved mockups are in
  `.superpowers/brainstorm/169135-1793016385/content/picker-styles.html`
  (git-ignored, for reference only).
- Opening and closing go through `ModeSurface` (kind `panel`), like the
  other Vesta panels. Per-mode theming of the picker and the Vesta hearth
  icon are later work.

### Fit (user-decided: a dropdown for how an image fills the screen)

Wallpapers from Wallhaven and GitHub come in every size, so the bottom bar
has a **Fit** dropdown with the four ways `awww` can place an image:

| Choice | `awww --resize` | Looks like |
|---|---|---|
| **Fill** (default) | `crop` | covers the screen, edges cropped |
| **Fit** | `fit` | whole image shown, bars around it |
| **Stretch** | `stretch` | covers the screen, proportions ignored |
| **Center** | `no` | original size in the middle |

- The live preview shows the chosen fit, so the user sees the result before
  pressing Set.
- The choice is remembered **per wallpaper** (a portrait image can stay on
  Fit while the rest use Fill); a wallpaper never set to anything uses the
  default, `defaultFit` in settings *(Claude's call)*.
- Bars (Fit, Center) use `awww`'s default black *(Claude's call)*.
- It reaches the command through a `{fit}` placeholder: the default
  wallpaper command becomes `awww img --resize {fit} -t none {}`. A custom
  command without `{fit}` simply ignores the dropdown, and the dropdown
  says so with a hint *(Claude's call)*.

### Using it

Every style behaves the same. Keys *(Claude's call, aimed at "as intuitive
as possible")*:

| Key | Does |
|---|---|
| `←` `→`, wheel, click a visible wallpaper | move to it |
| `Home` / `End` | first / last |
| `Enter`, or click the middle one | **Set** it |
| `K` | **Keep**: copy to another profile (a short list of profiles opens; Enter or click picks; with one other profile it copies straight there) |
| `F` | favourite / unfavourite |
| `R` | jump to a random one |
| `/` | search (focus the search field; Enter runs it, Esc leaves it) |
| `Tab` / `Shift+Tab` | next / previous source |
| `P` | profile switch (opens the list) |
| `?` | show these keys |
| `Esc` | close a list or the search first; otherwise close the picker |

Typing in the search field never triggers the letter keys.

### Profiles

- A profile has a **name** and a **folder** the user picks. There's no
  limit on how many.
- **Default** is created on first run with the folder `~/Pictures/wallpapers`
  *(Claude's call; it's the folder in use today)*. The user adds others,
  for example **Playground**, in settings.
- The **active profile** decides:
  - what the **Folder** source shows;
  - where downloads (Wallhaven, GitHub) are saved;
  - which favourites are shown (favourites belong to each profile
    *(Claude's call)*).
- **Keep** copies the current wallpaper into **any other profile** the user
  picks (user-decided: not only Default). If it's a remote one (Wallhaven,
  GitHub), it's downloaded straight into that profile's folder. A file with
  the same name already there isn't overwritten; the picker says it's
  already kept *(Claude's call)*.
- Settings can add, rename and remove profiles and change their folders.
  Removing a profile never deletes its folder or files *(Claude's call)*.
  The last profile can't be removed.
- The active profile is remembered across restarts.

### Sources

Every source is available in every profile.

- **Folder:** the profile's folder (images, animated GIF/WebP, and videos).
  Sort by name, newest, or colour, chosen in the settings view
  *(Claude's call)*. **Colour** orders by each file's average hue (an
  `ffmpeg` scale to one pixel, cached per file by path + modified time),
  greys last; it applies to the Folder source only *(Claude's call)*.
- **Favourites:** the profile's hearted wallpapers. Favourites are files:
  hearting a Wallhaven or GitHub wallpaper first downloads it into the
  active profile's folder, then hearts that file *(Claude's call)*. They're
  keyed by path.
- **Wallhaven:** search with the user's API key (optional) and filters, as
  in the old picker (`~/.config/qs-wallpaperpicker/services/Wallhaven.qml`
  is the reference for the API calls): categories, purity, sorting
  (including top-list range and a random seed kept across pages), ratios and
  minimum resolution. Previews use Wallhaven's own thumbnails
  (`thumbs.large`). Results load a page at a time, and the next page loads
  as you near the end of what's loaded *(Claude's call)*. Downloading saves
  into the active profile's folder under Wallhaven's file name. Without an
  API key, NSFW purity isn't offered (Wallhaven ignores it anyway).
  Defaults: categories general+anime+people on, purity SFW, sorting
  top-list over 1 month *(Claude's call)*.
- **GitHub:** repos the user adds in settings as `owner/repo`, optionally
  pinned to one folder (e.g. `Static91/Wallpaper-Collection` → `Desktop
  Wallpapers`).
  - **Listing:** one request lists the whole repo (git tree API, recursive),
    keeping only image files. The list is cached on disk and refreshed only
    when the user asks (a refresh button) *(Claude's call)*. Unauthenticated
    GitHub allows about 60 API requests an hour (hit during research), so
    the picker must never list on every open. An optional GitHub token in
    settings raises the limit.
  - **Folders are categories:** the repo's folders appear as a choice next
    to search (abstract, anime, Desktop Wallpapers…), so a 1.5 GB repo like
    `VectorZeroAI/Wallpapers` is browsed one folder at a time.
  - **Previews:** GitHub has no thumbnails. Each image is downloaded once
    (from `raw.githubusercontent.com`, which isn't API-limited) as it comes
    into view, shrunk into a small preview cache, and the full download is
    thrown away. The full image is downloaded again only on Set or Keep,
    straight into the profile folder *(Claude's call)*.
  - **Search** in a GitHub source filters by file and folder name.
  - A repo with a bad name, or no access, shows a clear message in the
    picker, not a blank list.

### Setting a wallpaper

1. Run the **wallpaper command** (a setting; default
   `awww img --resize {fit} -t none {}`, the user's current one with the fit
   made a placeholder) through
   `sh -c`, so pipes and `&&` work. `{}` is the file's path, shell-quoted for
   you; with no `{}` the path goes at the end. If it fails (non-zero exit),
   the picker says so and stops there: steps 2 and 3 are skipped
   *(Claude's call)*. The picker does not draw the desktop wallpaper itself:
   `awww` stays the backend, per the main spec.
2. Point `~/.cache/current_wallpaper_source` at the file and
   `~/.cache/current_wallpaper` at a still of it (the file itself for images
   and GIF/WebP, or a video's first frame via `ffmpeg`). Other tools (lock screens) read these;
   kept from today *(Claude's call)*.
3. Run `matugen image <still> -m <dark|light>` (niced, in the background),
   with the mode taken from Vesta's light/dark setting (`Settings.scheme`;
   dark when Vesta's core settings aren't there). Matugen recolours
   everything through the user's templates, **including Vesta** (below).
   Without matugen installed this step is skipped.

**Light/dark follows Vesta (user-decided).** The user's other apps (GTK,
Hyprland, yazi…) switch between light and dark with Vesta's own switch:
when `Settings.scheme` changes, the picker component re-runs step 3 on the
current wallpaper's still with the new mode. **Except kitty**, which always
stays dark (user-decided): its template is changed to read matugen's
`.dark` colours instead of `.default` (all 55 references in
`~/.config/matugen/templates/kitty-colors.conf`). The user mostly uses dark.

The picker then closes *(Claude's call: a setting keeps it open instead,
default closes)*.

Videos are listed and set like images, but whether they play depends on the
wallpaper command. `awww` doesn't play video; the docs point to `mpvpaper`.
The picker has no built-in video player *(Claude's call)*.

### Vesta's colours come from matugen (user-decided)

Vesta's Normal-mode "Wallpaper" palette is written by **matugen
templates**, not by the picker. Any user of the theme gets wallpaper colours
by adding the templates to their matugen config, picker or not.

- New templates in the repo: `extras/matugen/vesta-dark.json` and
  `extras/matugen/vesta-light.json`. Each writes Vesta's eight roles
  (`base`, `surface`, `overlay`, `text`, `subtext`, `accent`, `onAccent`,
  `urgent`) from matugen's dark or light scheme to
  `~/.cache/vesta/palette-dark.json` and `palette-light.json`, the files
  `core/Theme.qml` already reads. The role mapping onto Material roles is
  the builder's, chosen to look like the existing palettes (e.g. `base` ←
  `surface`, `accent` ← `primary`, `onAccent` ← `on_primary`, `urgent` ←
  `error`).
- One matugen run fills both files, because each template reads the dark or
  light variant explicitly. Switching Vesta between dark and light then
  needs no matugen re-run.
- `docs/components/wallpaper.md` (or a colours doc) gives the two
  `config.toml` entries to add.
- **The user's own matugen config** (`~/.config/matugen/config.toml`), as
  the user asked ("edit/add the templates for all apps as you see fit"):
  - add the two Vesta templates;
  - remove the `qs-wallpaperpicker` entry (that picker goes away);
  - remove the `dunst` entry: dunst isn't running any more, because Vesta's
    notifications replaced it *(Claude's call)*;
  - keep `yazi`, `gtk3`, `gtk4` and `hyprland` as they are (they follow
    matugen's mode, so they follow Vesta's light/dark);
  - change the kitty template to always use the dark colours (above).

  The builder makes a backup of the file first. This edits the user's
  config, not Vesta's repo, so it's a separate step the builder confirms
  with the user before doing.

### Settings (`~/.config/vesta/wallpaper.json`)

Edited from the picker's own settings view (the gear). When the Vesta
Settings window is also installed, its sidebar gets a **Wallpaper** entry
(shown only when the `wallpaper` component is installed). Clicking it
closes Settings and opens the picker straight on its settings view, through
a small `services/WallpaperPanel.qml` singleton (open, view), like
`SettingsPanel`/`QuickSettings` *(Claude's call)*. One settings screen, no
copy.

| key | default | meaning |
|---|---|---|
| `profiles` | `[{ "name": "Default", "folder": "~/Pictures/wallpapers" }]` | name + folder each |
| `activeProfile` | `"Default"` | |
| `style` | `"flat"` | `"flat"`, `"cover"`, `"arc"`, `"deck"`, `"slices"` |
| `miniStrip` | `true` | |
| `sort` | `"name"` | `"name"`, `"newest"`, `"colour"` |
| `wallpaperCommand` | `"awww img --resize {fit} -t none {}"` | `{}` = the file, `{fit}` = `crop`/`fit`/`stretch`/`no` |
| `defaultFit` | `"fill"` | `"fill"`, `"fit"`, `"stretch"`, `"center"` |
| `closeOnSet` | `true` | |
| `wallhavenApiKey` | `""` | |
| `wallhaven` | today's filter defaults | categories, purity, sorting, topRange, ratios, atleast |
| `githubRepos` | `[]` | `[{ "repo": "owner/repo", "folder": "" }]` |
| `githubToken` | `""` | optional |

Favourites are kept per profile in `~/.local/state/vesta/wallpaper-favourites.json`,
and each wallpaper's fit choice in `~/.local/state/vesta/wallpaper-fits.json`
(by path) *(Claude's call)*. The GitHub lists and the preview cache live under
`~/.cache/vesta/wallpaper/`. A hand edit of `wallpaper.json` applies live,
like Vesta's `settings.json`. Bad values fall back to defaults and never
crash the picker.

### Commands

IPC target `wallpaper`:
- `toggle`, for the user's SUPER+W bind (`qs -c vesta ipc call wallpaper toggle`);
- `set <file>` (a path, or a name in the active profile's folder);
- `random` (sets a random wallpaper from the active profile's folder);
- `current` (prints the current wallpaper's path).

The user swaps their SUPER+W bind and removes the old picker's autostart
themselves; Vesta never edits `~/.config/hypr`. The doc gives the lines.

## Non-goals

- **Moving anything over from the old picker** (user-decided): no import
  of its settings, Wallhaven key or favourites.
- Drawing wallpapers or playing video in Vesta; transitions are the
  wallpaper command's job.
- Per-mode theming of the picker, the Vesta hearth icon — later.
- Mobile/portrait filtering beyond what folders and Wallhaven ratios give.
- Uploading, deleting files from disk, or editing images.
- Sources other than the folder, Favourites, Wallhaven and GitHub.

## Anti-goals

- Hitting GitHub's rate limit in normal use.
- Downloading whole repos, or filling the profile folder with things the
  user only previewed.
- A Keep that silently overwrites a file, or a profile removal that deletes
  files.
- Letter keys firing while typing in search.
- The picker freezing while previews are made or matugen runs.
- Writing `~/.config/hypr`.

## Constraints

- Quickshell (QML), Vesta's structure: `components/wallpaper/` with a
  `qmldir`, services in `services/`, pure logic in `lib/*.js` with QtTest
  tests, small readable files with short comments (the user reads every
  change). Components import only `qs.core` and `qs.services`. Registry
  entry `"wallpaper"`. `deps` lists `awww`, `matugen`, `ffmpeg`, `curl`,
  plus whatever makes the previews (`ffmpeg` can scale images too).
- The settings file is the picker's own, read with Quickshell's
  `FileView`/`JsonAdapter` like `core/Settings.qml`.
- Network calls (Wallhaven, GitHub, downloads) run in the background
  (`curl` processes) with timeouts. A failure shows a short message in the
  picker and never blocks browsing.
- Live checks must not change the user's real wallpaper or matugen colours
  without saying so first, and must restore the wallpaper they had.

## Left to the builder

- Exact visuals: sizes, spacing, curves, animation timings (within the
  motion settings Vesta already has), and how the slices' slant looks.
- The preview cache size and cleanup, and how many previews load ahead.
- Matugen role mapping details, within "looks like the existing palettes".
- How the settings view is laid out, given the settings listed above.
- Which file handles what, within Vesta's conventions.

# Wallpaper

A full-screen wallpaper picker.

```sh
qs -c vesta ipc call wallpaper toggle
qs -c vesta ipc call wallpaper set <path or name in the active folder>
qs -c vesta ipc call wallpaper random
qs -c vesta ipc call wallpaper settings
qs -c vesta ipc call wallpaper current
```

## Setup

The picker works on its own. Vesta's "Wallpaper" colours (the `wallpaper`
palette, `normalPalette`) additionally need matugen to write the palette files
whenever a wallpaper is set. Do these once, in your own files:

1. **Palette templates.** Add to `~/.config/matugen/config.toml` (the installer puts the
   templates in `~/.config/quickshell/vesta/extras/matugen/`; from a clone use its
   `extras/matugen/`. The templates read
   `colors.<role>.dark.hex` / `.light.hex` explicitly, so both files are written
   on every run):

   ```toml
   [templates.vesta-dark]
   input_path  = "~/.config/quickshell/vesta/extras/matugen/vesta-dark.json"
   output_path = "~/.cache/vesta/palette-dark.json"

   [templates.vesta-light]
   input_path  = "~/.config/quickshell/vesta/extras/matugen/vesta-light.json"
   output_path = "~/.cache/vesta/palette-light.json"
   ```

   Each file holds Vesta's eight roles: `base` (surface), `surface`
   (surface_container_high), `overlay` (surface_container_highest), `text`
   (on_surface), `subtext` (on_surface_variant), `accent` (primary), `onAccent`
   (on_primary), `urgent` (error). Vesta picks `palette-<scheme>.json` by its
   own dark/light switch.
2. **Light and dark of other apps** follows Vesta's switch: the picker runs
   `matugen image <still> -m <scheme>`, so a template using `.default` changes
   with it. To keep an app always dark, use `.dark` in its template, e.g. for
   kitty `background {{ colors.surface.dark.hex }}` instead of
   `{{ colors.surface.default.hex }}`.
3. **Open it** with a bind in your Hyprland config:

   ```lua
   hl.bind("SUPER + W", hl.dsp.exec_cmd("qs -c vesta ipc call wallpaper toggle"))
   ```

4. **Retire the old picker** (`qs-wallpaperpicker`) if you had it: remove its
   autostart line and its old `SUPER + W` bind, and its template entry
   (`[templates.qs-wallpaperpicker]`) from the matugen config.
5. **Video wallpapers.** `awww` (the default `wallpaperCommand`) doesn't play
   video; for videos set the command to a player, started in the background
   with its output closed, e.g.
   `wallpaperCommand = "pkill mpvpaper; setsid -f mpvpaper -o 'no-audio loop' '*' {} >/dev/null 2>&1"`.
   The command must finish: one still running after 30 s is stopped (with
   everything it started in its process group) and the set fails with "The
   wallpaper command didn't finish — does it stay in the foreground?".
   Switching back to images needs the command changed back, or mpvpaper keeps
   running. Image-only setups keep the default.

## The picker

`toggle` opens it over the whole focused screen (layer `vesta-wallpaper`, on
the overlay layer, keyboard held exclusively while open). It opens on the
wallpaper in use when that's in the list (also when the fresh listing arrives
after it opened), else on the first one, and keeps the source between
openings. Switching source stays on the same wallpaper if the new source has
it, else goes to its first. The window stays on the monitor it opened on.

- **Behind:** the middle wallpaper full-screen, drawn the way its Fit says and
  dimmed 35 % (`Backdrop.qml`). The picker draws it itself: nothing is set
  until Set. GIFs and animated WebPs animate (every WebP goes through
  `AnimatedImage`; the badge stays GIF-only), videos show their still. A new one fades in over
  the old once loaded, after a 90 ms settle. While `←`/`→` is held down
  (auto-repeating) no full picture loads at all; the one landed on loads
  when the key is let go. A Wallhaven or GitHub one shows its small picture
  (the card's, at the width the style's cards load it, so it comes from
  the same cache: the thumbnail, or the GitHub preview) full-screen at once,
  held key or not, drawn with the same Fit (for Center stretched to the
  size the full picture will have, `resolution` / device pixel ratio, so
  the framing doesn't jump; when that size isn't known, as for every GitHub
  one, it is drawn like Fill, cropped, never out of shape), and the full
  picture fades in over it when loaded. With the picker hidden (`H`) a
  single press loads at once (no settle) and the fade is 80 ms instead of
  220 (none with Reduce motion). Closed, it holds no picture.
- **Top** (`TopBar.qml`): the profile (`Default ▾`), the source tabs, search
  and the gear. All four sources work. The profile switch opens the profile
  list; search runs on Enter for Wallhaven and GitHub (the other sources
  ignore it); the gear opens the settings view. On the GitHub tab a bar of choosers
  joins the row: the repo (only with more than one), the folder and refresh.
- **Middle** (`Carousel.qml`, `Card.qml`): the cards, placed by the `style`
  setting through `services/lib/carousel.js` (tests: `tests/tst_carousel.qml`).
  Flat: the middle card big, two neighbours each side shrinking (×0.62,
  ×0.42) and fading. Cover flow turns the neighbours 55° away; Arc rides them
  on a curve, tilted; Deck stacks and fans them behind, dimmed (values from
  the approved mockup, scaled to the card width). Any other value draws Flat.
  Slices (`Slice.qml`) is its own shape: 7 slanted strips across twice the
  card width, the middle one wide, the others narrow ones you can click;
  every slice fills its slanted shape and crops (they're parts of
  wallpapers); the slant is a Shape mask on a layer. Each card is
  the screen's shape and shows its whole picture fitted inside (a 512 px wide
  preview), framed to the picture's own shape, with a "Video"/"GIF" badge and
  "In use" on the wallpaper set now. Cards exist only for what the style
  shows plus one waiting past each edge (`C.reach(style) + 1` a side: 7 for
  Flat and Arc, 9 for the others), and none while closed, so a folder of thousands stays light; a
  card keeps its wallpaper while it stays in that window, so a move by one
  slides the same cards along.
- **Mini strip** (`MiniStrip.qml`, `miniStrip` setting): a row of 96 px
  thumbnails of every wallpaper in a `ListView` (only the ones in view are
  built, and none while it's switched off or the picker is closed), the
  current one outlined and kept centred; click jumps. The cards lift 20 px
  while it shows.
- **Bottom** (`BottomBar.qml`): name, pixel size (once loaded), file size and
  position; the heart; Fit; Keep; Set. Hidden when there's
  nothing to act on.
- **Fit** (`FitMenu.qml`): Fill, Fit, Stretch, Center, remembered per
  wallpaper (`WallpaperState.setFit`); the default one is marked. When the
  `wallpaperCommand` has no `{fit}`, the menu says the choice only changes the
  preview.
- **Empty:** a missing folder, an empty one and no favourites each show a
  short note (`EmptyNote.qml`) instead of the cards.
- **Messages** (`Toast.qml`): a failed set shows the error for 4 s; a set
  shows its name when `closeOnSet` is off.

| Key | Does |
|---|---|
| `←` `→`, wheel, click a card | move |
| `Home` / `End` | first / last |
| `Enter`, click the middle card | Set (on a repo with no list: refresh it) |
| `F` | favourite in the active profile |
| `R` | jump to a random one |
| `Tab` / `Shift+Tab` | next / previous source |
| `/` | the search field (Esc leaves it) |
| `K` | Keep: copy to another profile |
| `P` | the profile list |
| `[` / `]` | previous / next profile (wraps; also while hidden, which it stays; in a hidden profile, back to the one before) |
| `G` / `C` | GitHub: the repo list / the folder list |
| `F5` | GitHub: list the repo again |
| `H`, the eye button | hide everything but the wallpaper, undimmed, to see it as it would be set; every key above still works, and `H`, `Esc` or a click brings the rest back |
| `?` | the keys (any key closes it) |
| `Esc` | show a hidden picker, else close an open list, the Fit menu or the keys first, else the picker (in the settings view: back) |

While the search field has the focus, every key is the field's. While the
keys list is open, any key only closes it. With the Fit
menu open, `↑`/`↓` pick and `Enter` closes it. Moves animate with the Motion
speed setting and not at all with Reduce motion.

## Profiles and Keep

`P` or a click on the profile name opens `ProfileMenu` (all profiles, the
active one ticked); `Up`/`Down`/`Enter` or a click picks, and the choice is
saved as `activeProfile` and the folder lists again. `[` and `]` step to the
previous / next profile the same way (wrapping round) and say "Profile:
<name>"; with one profile a toast says to add another. Each profile has its
own style, mini strip, sort, default fit, Wallhaven filters and GitHub repos
(see Settings), so all of these change with it: the Wallhaven results search
again when the new profile's filters differ (at once if Wallhaven is
showing, else when it is next picked; a hand edit while the picker is
closed, on the next opening), and the GitHub repo goes back to the
new profile's first when it doesn't have the chosen one. `K` or Keep copies the
middle wallpaper into another profile: with one other profile it goes
straight there, with more `KeepMenu` lists them (same keys), with none a toast
says to add one in settings. An open list swallows every key but its own and
`Esc`, so letters never reach the carousel. Both lists are thin wrappers of
`ListMenu.qml`. `F` hearts for the active profile only.

### Hidden profiles

A profile marked hidden (the eye button by it in the settings view, or
`"hidden": true` on it in `wallpaper.json`) is left out of the profile list,
`[` / `]`, Keep's targets and the settings view's profile rows (`W.visibleProfiles`).
To open it, type its exact name in the search field and press Enter on the
Folder or Favourites tab (`W.hiddenNamed`); the field is cleared. On
Wallhaven and GitHub, Enter always searches as usual.
It is held in memory only (`WallpaperSettings.sessionPick`), never saved as
`activeProfile`: `normalize` moves a hidden `activeProfile` to the first
visible one, and if every profile is hidden the first shows again. While in
it, its own look settings apply and the settings view edits it
(`s.realActive`, `W.applyChange(..., target)`) and lists its row. `[` or `]`
goes back to the profile it was entered from, `P` lists the visible ones,
and closing the picker leaves it the same way (`WallpaperSettings.leaveHidden`),
so a later opening, or a restart, never shows it. Hiding the profile in use
keeps you in it until you leave; showing it again saves it as the active
one. The last visible profile can't be hidden or removed. Its favourites,
downloads and folder work as for any profile.

### Mode profiles

Each installed mode with wallpapers (its pack's `wallpapers`, e.g.
Spider-Man's `~/Pictures/vesta-modes/spider-man`) adds a profile to the list,
in every mode. It's read-only: `ProfilesBlock` lists only your own profiles,
so it can't be renamed, removed or re-pointed, and it's never written to
`wallpaper.json` (`W.withModeProfiles` adds it to `WallpaperSettings.s` only;
writes start from the file). If you already have a profile with that name,
the mode's shows as `<name> (mode)`. While its mode is on, the picker opens it
by default; picking another profile (`WallpaperSettings.pickProfile`) holds
until the next mode switch. A mode profile uses the look settings of your
own active profile (`s.realActive`), which is what "This profile" in the
settings changes. Keep can copy wallpapers into it, so adding your own is a
Keep away.

## Wallhaven

`Wallhaven` (`services/Wallhaven.qml`) holds the results: `search(query)`
(page 1, clears the list), `more()` (the next page, if `page < lastPage` and
nothing is loading; after a failed page it waits 4 s before trying again), `items`, `loading`, `error` (short text,
cleared by the next search), `query`, and `stale()` (true when the active
profile's filters or the key differ from the last search's). It asks
`curl -fsS --max-time 20 --url <url>` (the URL from `W.wallhavenUrl` with the
active profile's filters, the random-sort seed kept across pages; without
an API key purity is forced to SFW). The `wallhavenApiKey` goes to curl on
stdin (`-K -`) as an `X-API-Key` header, never in the URL or on the command
line; a key Wallhaven refuses (401) shows as "Couldn't reach Wallhaven". It parses with `W.parseWallhaven`. An item's `name` is the basename of
its `url`; one that isn't plain `[\w.-]+`, or whose `url` or thumbnail isn't
`https://`, is dropped. Each item's `path` is
its thumbnail's address, so the picker names it the way it names a file. The
thumbnail is Wallhaven's `original` one, which keeps the picture's shape
(its `large` one is always cut to 16:9, so every picture looked cropped).
Nothing loads until the Wallhaven tab is first picked.

The cards and mini strip show the thumbnail (`Picture.qml` passes an
`https://` path through as the URL). The backdrop loads the full picture of
the one stopped on (its `url`, in memory only, after the usual short settle),
so every Fit, Center included, looks as it will once set; files are saved
only by Set, Keep or a heart. The Fit is kept in memory for a remote item
until it is set. The window asks for
another page when the middle one is within 5 of the end of what's loaded.
A failure shows as the empty note (no results) or a toast (a later page);
Folder and Favourites are never blocked.

Set, `F` and Keep on a remote item download it first.
`Wallpaper.fetch(item, then)` puts it in the active profile's folder under
`name` (the same way as Keep, below) and calls `then(path)` with the file it
became. A remote one already placed in the profile (see below) isn't
downloaded again.
A fit picked for the remote item is saved for the local file (`WallpaperState.setFit`) after Set, `F` or Keep. Set then runs `Wallpaper.set(localPath, fit)`; `F` hearts the local file (and
a second `F` on an already hearted one just removes the heart). A download
that lands in the active folder lists the folder again, so it shows in Folder
and Favourites at once.

`Wallpaper.keep(item, profileName)` (`{ name, path }`, or `{ name, url }` for a
remote one) runs `services/lib/keep.sh` (`sh keep.sh <dir> <name> <src>
<file|url> <known>`, every value its own argument; tests:
`tests/keep_test.sh`). It makes the target folder if it's missing, copies
(`cp`, or `curl -fL --max-time 120`, https only) to a hidden temp file in it
first, then:
a free name is taken with `mv -n` (a file made meanwhile is never
overwritten); a taken name whose file has the same contents (`cmp -s`) means
it is already there (exit 3: Set uses it, Keep says "Already kept in X", which
comes as `failed`); a taken name with different contents puts it under the
next free `name (2).ext`, `(3)`... The temp is removed on every exit path.
`kept(name, profile)` follows a new copy; a file's own saved fit goes with
the copy. One keep runs at a time. Names are only file names, not identities
(a GitHub repo has many `1.jpg`), so every remote item's local file is
recorded in `WallpaperState.remoteFiles`
(`~/.local/state/vesta/wallpaper-remote.json`, `{ "profile|url": path }`):
the heart, a repeated Set and "already kept" go by that record, not by the
name, and only while the recorded file is still there inside the profile's
folder (after the folder changes, or a removed profile is added again with
another folder, it is fetched anew). (Wallhaven no longer has a name-only shortcut:
a wallpaper placed before the record existed is downloaded once more and
found identical.)

## GitHub

`GithubWallpapers` (`services/GithubWallpapers.qml`) lists the repos in
the active profile's `githubRepos` (`[{ repo: "owner/repo", folder: "" }]`; the first entry of a
repo name counts). Nothing is ever asked of GitHub by itself: a repo's list
is read only by `refresh(repo)`, one `curl -fsS --max-time 30 --url
<git/trees/HEAD?recursive=1>`, from the refresh button, `F5`, or `Enter` /
the button on the "Refresh to list this repo" note shown while a repo has no
list. With a `githubToken` the `Authorization: Bearer` header goes to curl on
stdin (`-K -`), never on the command line. The reply is parsed by
`W.parseGithubTree(text, pin, repo)` and saved, with the pin and the time, in
`<cache>/wallpaper/github/<owner>__<repo>.json`, only on success; a failed
refresh leaves the old file and list. A cache made for another pin is
ignored. curl's `-f` hides the body, so its status picks the message: 403 or
429, or a 403 with `x-ratelimit-remaining: 0` or `retry-after` (the headers
come from `-D /dev/stderr`), "GitHub's hourly limit is used up — try later or
add a token in settings"; any other 403 "No access to owner/repo"; 404 "Repo not found: owner/repo", 401 "GitHub didn't accept the
token in settings", no reply "Couldn't reach GitHub", anything else "GitHub
sent something unexpected". With no list the message is the empty note (with
"Try again"); with one it is a toast. A `truncated` tree shows "This repo is
too big to list fully" under the top bar.

`items` is the chosen folder of the chosen repo (the folder list is the
repo's top-level folders, or the pin's subfolders; "All folders" is every
file), narrowed by the search field's text (run on Enter): names and folders
matching within the chosen folder, or the whole repo when none is chosen
(`W.filterByName`). An item is
`{ path, url, name, folder, kind, remote: "github", size: 0, resolution: "" }`;
`path` and `url` are the raw address (`W.rawUrl`), `name` the file's basename,
so the picker, Set, `F` and Keep treat it like a Wallhaven item (download
into the active folder on demand, fit kept until then).

Choosers: `G` opens the repo list, `C` the folder list (also clickable;
`RepoMenu.qml` and `FolderMenu.qml`, thin wrappers of `ListMenu.qml`, which
scrolls when taller than 520 px). Picking a repo clears the folder.

**Previews.** GitHub has no thumbnails. `Picture.qml` recognises a raw
address and shows `previewOf(url)`, `<cache>/wallpaper/previews/<md5(url)>.jpg`,
once it exists; until then the card shows its neutral placeholder. Each
`Picture` calls `want(url)` while it exists and `drop(url)` when it goes, so
only cards in the carousel's window and the strip's visible thumbs ask (the
backdrop loads the raw image itself, `Picture { full: true }`). A wanted preview that is missing is made, at most three at a
time, by one `sh`: `curl -fsS --max-time 60 -o <hidden temp> --url <raw>`,
`ffmpeg -vf scale=512:-1 -frames:v 1` to a `.part.jpg`, `mv` into place; the
temp and the part are removed on every exit path, and any left by a killed
shell are removed when the service starts. Every curl here, Wallhaven's and
Keep's takes `--proto =https --proto-redir =https`: an address from a reply
can't read a local `file://` or reach another protocol. A failed preview is
tried again only
when a picture asks for it a minute later or more, or after a refresh (which
also retries the ones on screen). The preview cache is never pruned. The full image is only downloaded by Set, `F` or Keep.

## The settings view

The gear, `ipc call wallpaper settings` or the Wallpaper entry in the Settings
window (`WallpaperPanel.show("settings")`) opens `SettingsView.qml` in place of
the carousel; Esc or Back returns to browsing. One scrolling column in two
groups. **This profile — <name>** (the active one's own settings): Look
(style, mini strip, sort, default fit), Wallhaven filters (categories,
purity, sorting, top range, ratios, minimum resolution) and GitHub repos
(each with a pinned folder, refresh and remove). **All profiles**: Profiles
(add, rename, change folder, remove; a new one starts with a copy of the
active profile's settings), Setting a wallpaper (command, close after
setting), Wallhaven (API key) and GitHub (token). Tab
moves between fields and buttons, Enter or Space presses one; letter keys never
reach the picker. Text fields commit on Enter or when focus leaves and then show
what was saved; Esc in a field puts the saved text back and leaves the field
(a second Esc leaves settings). The API key and token are masked with a show/hide button. NSFW
and Sketchy turn on only with an API key. Renaming a profile moves its
favourites and downloaded-file records to the new name
(`WallpaperState.renameProfile`) and the active mark with it; removing one only
drops it from the list (the folder and files stay) and the last can't be
removed; a profile's settings go with it through a rename or a new folder.
A change Wallhaven's filters or key made searches again on leaving (when
Wallhaven is showing; else when it is next picked).
Every change goes through `WallpaperSettings.setMany` (the whole file, cleaned);
when that's refused (loading, or the file has an error) a toast says
"Couldn't save". The rows are `Opt*.qml` (own copies; components can't share
the Settings window's).

## Setting a wallpaper

`Wallpaper` (`services/Wallpaper.qml`) runs these steps in order and stops at
the first failure (`failed(message)`, with the command's stderr tail):

1. The `wallpaperCommand` through `sh -c` (`{}` the quoted path, `{fit}` the
   awww fit; no `{}` appends the path), under `timeout -k 5 30`. A non-zero
   exit stops here. A command still running after 30 s is stopped with its
   whole process group and the set fails with "The wallpaper command didn't
   finish — does it stay in the foreground?", so later sets aren't stuck
   behind it; a player must background itself (see Setup).
2. `~/.cache/current_wallpaper_source` -> the file and `~/.cache/current_wallpaper`
   -> a still of it (the file itself, or a video's first frame).
3. `nice -n 19 matugen image <still> -m <dark|light>` in the background, only
   when matugen is installed. The mode is `Settings.scheme`; anything but
   `light` is dark. One matugen runs at a time and is never stopped part-way;
   one asked for meanwhile (another set, `rematugen()`) waits and only the
   latest waiting one runs, so the colours end up the last wallpaper's.

One set runs at a time; sets asked for meanwhile queue and only the latest
runs. `done(path)` follows a success; the component then closes the picker
when `closeOnSet` is on. A light/dark change in Vesta re-runs step 3 on
`current_wallpaper` (`rematugen()`, not at startup, and not before a wallpaper
was ever set). `random()` picks a wallpaper in the active folder other than the
current one. `stillOf(path)` is the file itself, or a video's cached still
(`~/.cache/vesta/wallpaper/stills/<md5>.jpg`, made with ffmpeg; `""` until
`stillReady(path)`). Stills are made one at a time, at most 20 s each
(`timeout`); a video being set goes ahead of the ones only browsed past.

## Folder and favourites

`WallpaperFolder` (`services/WallpaperFolder.qml`) lists the active profile's
folder (`find -maxdepth 1`, hidden files and non-wallpapers skipped) into
`items`: `{ path, name, mtime, size, kind }`, `kind` being `image`, `animated`
or `video`, sorted by the `sort` setting. `error` is `missing` (no such
folder), `empty` (no wallpapers) or `""`. It lists again when the active
profile or its folder changes and whenever the picker opens (there is no file
watch); a `sort` change only re-sorts. `favourites` is the part of `items` the
active profile has hearted, in the same order.

Colour order needs each file's average hue. While `sort` is `colour`, missing
hues are worked out one file at a time in the background (`ffmpeg` scales the
frame to 1x1) and the list re-sorts after they settle (300 ms), not on every
file. They are kept in `~/.cache/vesta/wallpaper/hues.json`, keyed
`path|mtime`; a file ffmpeg can't read is remembered too and not tried again
until its mtime changes. Greys and files without a hue sort last.

## Settings

`~/.config/vesta/wallpaper.json`, written with its defaults on first run.
Hand edits apply live; anything invalid is replaced by its default in memory
and the file is cleaned the next time Vesta writes it.

```json
{
    "profiles": [
        { "name": "Default", "folder": "~/Pictures/wallpapers",
          "settings": { "style": "flat", "miniStrip": true, "sort": "name", "defaultFit": "fill",
                        "wallhaven": { "categories": "111", "purity": "100", "sorting": "toplist",
                                       "topRange": "1M", "ratios": "", "atleast": "" },
                        "githubRepos": [] } }
    ],
    "activeProfile": "Default",
    "wallpaperCommand": "awww img --resize {fit} -t none {}",
    "closeOnSet": true,
    "wallhavenApiKey": "",
    "githubToken": ""
}
```

| Key | Where |
|---|---|
| `style`, `miniStrip`, `sort`, `defaultFit`, `wallhaven` (the filters), `githubRepos` | per profile, in its `settings` (`W.PROFILE_KEYS`) |
| `wallpaperCommand`, `closeOnSet`, `wallhavenApiKey`, `githubToken`, `profiles`, `activeProfile` | top level, shared by all profiles |

`W.normalize` cleans each profile's `settings` key by key; a missing or
invalid one takes the top-level value of the same name when that is valid,
else the default. That is the migration from the older flat file (those keys
at the top): every existing profile starts with what it said, so nothing
changes until a profile is changed. The cleaned settings also repeat the
active profile's values at the top (`WallpaperSettings.s.style` and so on
follow a profile switch); `W.forDisk` leaves those out of the file.
`set`/`setMany` (`W.applyChange`) put a per-profile key into the active
profile's `settings` (the new one when the same change switches profile) and
the rest at the top.

## State

`~/.local/state/vesta/wallpaper-favourites.json` (`{ profile: [path…] }`) and
`wallpaper-fits.json` (`{ path: fit }`). `wallpaper-remote.json` (`{ "profile|url": path }`: where each remote wallpaper landed).

## Uses

`Wallpaper`, `Wallhaven`, `GithubWallpapers`, `WallpaperFolder`, `WallpaperSettings`, `WallpaperState`, `WallpaperPanel` (all in `services/`);
the decisions are in `services/lib/wallpaper.js`, tested in
`tests/tst_wallpaper.qml`; card placement in `services/lib/carousel.js`
(`tests/tst_carousel.qml`); file sizes from `units.js`.

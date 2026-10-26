# Wallpaper Picker Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A `wallpaper` component replacing qs-wallpaperpicker: a full-screen carousel picker (five styles, optional mini strip) over Folder / Favourites / Wallhaven / GitHub sources, with profiles, Keep-to-profile, a per-wallpaper Fit, setting through the user's wallpaper command and matugen, and Vesta's own palette written by matugen templates.

**Architecture:** Every decision is a pure function in `services/lib/wallpaper.js` (commands, settings normalising, profiles, Keep, sorting, Wallhaven/GitHub URLs and parsing) and `services/lib/carousel.js` (where each card sits in each style), tested with qmltestrunner. Services own state and side effects: `WallpaperSettings` (the picker's own `~/.config/vesta/wallpaper.json`), `WallpaperState` (favourites, fits), `WallpaperPanel` (open/view, so the Settings window can open it), `Wallpaper` (set, current, random), and one service per remote source. `components/wallpaper/` is only the window, its bars, the carousel, the settings view and the IPC.

**Tech Stack:** Quickshell 0.3 (`Quickshell.Io` FileView/JsonAdapter/Process, `Quickshell.Wayland`, `Quickshell.Hyprland`, `Qt.labs.folderlistmodel`, QtQuick `Image`/`AnimatedImage`), `curl`, `ffmpeg`, `awww`, `matugen` 4.2, Wallhaven API v1, GitHub REST (`git/trees/HEAD?recursive=1`) and `raw.githubusercontent.com`.

**Spec:** `docs/superpowers/specs/2026-10-26-wallpaper-picker-design.md`

## Global Constraints

- Settings file `~/.config/vesta/wallpaper.json` (the component's own), keys and defaults verbatim: `profiles` `[{ "name": "Default", "folder": "~/Pictures/wallpapers" }]`, `activeProfile` `"Default"`, `style` `"flat"` (`"flat"|"cover"|"arc"|"deck"|"slices"`), `miniStrip` `true`, `sort` `"name"` (`"name"|"newest"|"colour"`), `wallpaperCommand` `"awww img --resize {fit} -t none {}"`, `defaultFit` `"fill"` (`"fill"|"fit"|"stretch"|"center"`), `closeOnSet` `true`, `wallhavenApiKey` `""`, `wallhaven` `{ categories: "111", purity: "100", sorting: "toplist", topRange: "1M", ratios: "", atleast: "" }`, `githubRepos` `[]` (`[{ repo: "owner/repo", folder: "" }]`), `githubToken` `""`.
- Fit → `awww --resize`: fill→`crop`, fit→`fit`, stretch→`stretch`, center→`no`.
- State: favourites `~/.local/state/vesta/wallpaper-favourites.json` (`{ profileName: [path…] }`), fits `~/.local/state/vesta/wallpaper-fits.json` (`{ path: fit }`). Cache: `~/.cache/vesta/wallpaper/` (GitHub lists `github/<owner>__<repo>.json`, previews `previews/<md5(url)>.jpg`, hues `hues.json`, video stills `stills/`).
- Previews (cards, opened slice, mini strip) always show the whole image (fit inside, never cropped); only narrow side slices show part. The backdrop shows the chosen Fit. Animated GIF/WebP animate in the middle preview; videos show a still.
- The picker never runs the wallpaper command while browsing. Set = command (`sh -c`, path shell-quoted, `{fit}` substituted; no `{}` → path appended) → on success `~/.cache/current_wallpaper_source` and `~/.cache/current_wallpaper` symlinks → `nice -n 19 matugen image <still> -m <Settings.scheme, or dark>` in the background (skipped without matugen). A failed command shows a message and skips the rest. `closeOnSet` closes after.
- When `Settings.scheme` changes, the component re-runs the matugen step on the current still with the new mode.
- Keys: ←/→/wheel/click move; Home/End; Enter or click middle = Set; K Keep; F favourite; R random; / search; Tab/Shift+Tab source; P profiles; ? keys help; Esc closes a list/search first, else the picker. Letter keys never fire while the search field has focus. Window takes keyboard focus `Exclusive` while open.
- GitHub: one `git/trees/HEAD?recursive=1` request per repo, cached, refreshed only by the user's refresh button; optional token as `Authorization: Bearer`. Never list on open.
- Never write `~/.config/hypr`. Never change the user's real wallpaper or run matugen for real in a live check without restoring the wallpaper they had (`~/.cache/current_wallpaper_source` before/after); prefer a test command (`wallpaperCommand` set to an `echo … >> log`) in an isolated dev instance (XDG dirs in scratch).
- Vesta conventions: components import only `qs.core`/`qs.services`; `qmldir` per component folder (alphabetical); pure logic in `lib/*.js` with tests; small files, short plain comments; `scripts/test.sh` and `scripts/smoke.sh` pass after every task; review the staged diff before every commit; commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`; docs move with the code (`docs/components/wallpaper.md`, `docs/core.md`, README).

## Review Focus

1. File names with spaces, quotes or `$` reaching `sh -c` must be one safe argument — `test_commandQuotesPath` (Task 1).
2. Keep into a profile whose folder already has that file name never overwrites — `test_keepPlanExisting` (Task 1), live in Task 7.
3. GitHub 403 (rate limit), 404 (bad repo) and a truncated tree show a clear message and leave the cached list untouched — `test_githubError` (Task 1), live in Task 9 with a bad repo name.
4. A profile whose folder is missing or empty shows an empty-state message, never a crash or a stale list — Task 4 live check.
5. A hand-edited `wallpaper.json` with junk (profiles not a list, unknown activeProfile/style/sort/fit, repo not `owner/repo`) falls back per key — `test_normalizeJunk` (Task 1).

---

### Task 1: Pure logic

**Files:**
- Create: `services/lib/wallpaper.js`, `tests/tst_wallpaper.qml`

**Interfaces (all pure):**
- `DEFAULTS` (the settings object above).
- `normalize(raw)` → a full settings object: each key valid or its default; `profiles` keeps entries with non-empty unique `name` and non-empty `folder` (≥ 1, else default); `activeProfile` must name a profile, else the first; `githubRepos` keeps `{repo}` matching `/^[\w.-]+\/[\w.-]+$/`.
- `expandHome(path, home)` → `~/x` → `home + "/x"`.
- `fitArg(fit)` → `"crop"|"fit"|"stretch"|"no"` (unknown → `"crop"`).
- `shellQuote(s)` → `'…'` with `'` as `'\''`.
- `commandFor(template, path, fit)` → the `sh -c` string: every `{}` → `shellQuote(path)`, `{fit}` → `fitArg(fit)`; no `{}` → `" " + shellQuote(path)` appended.
- `isVideo(name)`, `isAnimated(name)`, `isWallpaper(name)` by extension (images `jpg jpeg png webp bmp`, animated `gif` (+`webp` treated as image), videos `mp4 webm mkv mov m4v`).
- `sortItems(items, sort, hues)` → new array: `name` (case-insensitive), `newest` (`mtime` desc), `colour` (`hues[path]` = `{ h, s }`: greys (`s < 0.12`) last, else by `h`; unknown hue last).
- `hueOf(r, g, b)` → `{ h: 0–360, s: 0–1 }`.
- `profileOps`: `addProfile(list, name, folder)`, `renameProfile(list, old, new)`, `removeProfile(list, name)` → `{ list, error }`; errors `"exists"`, `"empty"`, `"last"`.
- `keepPlan(name, existingNames)` → `{ ok: true }` or `{ ok: false, reason: "exists" }`.
- `nextSource(sources, cur, step)` → wraps (sources `["folder","favourites","wallhaven","github"]`).
- `wallhavenUrl(filters, apiKey, query, page, seed)` → `https://wallhaven.cc/api/v1/search?…` with `categories`, `purity` (`"100"` forced when no key), `sorting`, `topRange` only when sorting is `toplist`, `ratios`/`atleast` when set, `q` when set, `seed` when sorting is `random` and page > 1, `page`, `apikey` when set.
- `parseWallhaven(text)` → `{ items: [{ id, url, thumb, name, resolution, size, remote: "wallhaven" }], lastPage, seed }` or `{ error }`; `name` = basename of `path`.
- `githubTreeUrl(repo)`, `rawUrl(repo, path)` (encode each path segment; `HEAD` ref).
- `parseGithubTree(text, folder)` → `{ items: [{ path, name, folder, url }], folders: [sorted unique top-level-under-pin folders], truncated }` keeping `isWallpaper` blobs under `folder` (if set); or `{ error: "rate-limit"|"not-found"|"bad-reply" }` (`message` containing "rate limit" → rate-limit; "Not Found" → not-found).
- `filterByName(items, query)` → case-insensitive match on `name` or `folder`.

- [ ] **Step 1: Tests** in `tst_wallpaper.qml`: `test_normalizeDefaults` (`normalize(null)` deep-equals `DEFAULTS`); `test_normalizeJunk` (profiles `"x"` → default; activeProfile `"Nope"` → first; style `"wobble"` → `"flat"`; `defaultFit` 3 → `"fill"`; repo `"bad repo"` dropped); `test_commandQuotesPath` (`commandFor("awww img --resize {fit} {}", "/w/it's $x.jpg", "fit")` → `awww img --resize fit '/w/it'\''s $x.jpg'`); `test_commandAppendsPath` (`"swww img"` → `swww img '/a.png'`); `test_fitArg` (four + unknown); `test_sortColour` (grey last, hue order, unknown last); `test_hueOf` (red 0, green 120, grey s 0); `test_profileOps` (add duplicate → exists; remove last → last; rename to existing → exists); `test_keepPlanExisting`; `test_nextSource` (wrap both ways); `test_wallhavenUrl` (no key forces purity 100 and omits apikey; topRange only with toplist; seed only page > 1 with random); `test_parseWallhaven` (fixture of two results: fields mapped, `lastPage` from `meta.last_page`, `seed` from `meta.seed`); `test_githubTree` (fixture with blobs/trees/non-images, pin `"Desktop Wallpapers"`); `test_githubError` (rate-limit, not-found, garbage); `test_rawUrlEncodes` (space → `%20`, slashes kept); `test_filterByName`.
- [ ] **Step 2:** `scripts/test.sh` → FAIL (`wallpaper.js unavailable`).
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `scripts/test.sh` → pass.
- [ ] **Step 5:** Commit `feat: wallpaper picker decision logic`.

### Task 2: Settings, state, panel service, component skeleton

**Files:**
- Create: `services/WallpaperSettings.qml` (FileView + JsonAdapter on `Paths.configDir + "/wallpaper.json"`, written with defaults on first run, hand edits live; exposes `readonly property var s: W.normalize(raw)` plus setters `set(key, value)` that write normalised values), `services/WallpaperState.qml` (favourites and fits JSON in `Paths.stateDir`: `isFavourite(profile, path)`, `toggleFavourite(profile, path)`, `fitOf(path)` → saved or `WallpaperSettings.s.defaultFit`, `setFit(path, fit)`), `services/WallpaperPanel.qml` (`open`, `view: "browse"|"settings"`, `toggle()`, `show(view)`, `close()`, same 300 ms guard as `QuickSettings`), `components/wallpaper/{Main.qml, qmldir, deps}`, `docs/components/wallpaper.md`
- Modify: `core/lib/registry.js` (`"wallpaper"` after `"settings"`), `tests/tst_registry.qml` (`test_wallpaperIsAComponent`), `docs/core.md` (services list), README component list
- `deps`: `quickshell awww matugen ffmpeg curl`

**Interfaces:**
- Consumes Task 1.
- Produces: `WallpaperSettings.s` (normalised object), `WallpaperSettings.set(key, value)`, `WallpaperSettings.activeFolder` (expanded), `WallpaperState.*` above, `WallpaperPanel.*` above. `Main.qml` holds the `IpcHandler` target `wallpaper` with `toggle()`; later tasks add `set`, `random`, `current`.

- [ ] **Step 1: Test** `test_wallpaperIsAComponent`. **Step 2:** FAIL. **Step 3:** implement. **Step 4:** tests + smoke; live (isolated dev instance): first run writes `wallpaper.json` with the defaults; a hand edit with junk is normalised in memory, not crashing; favourites/fits files round-trip via a temporary IPC call (removed before commit).
- [ ] **Step 5:** Commit `feat: wallpaper settings, state and component skeleton`.

### Task 3: Setting a wallpaper

**Files:**
- Create: `services/Wallpaper.qml` — `set(path: string, fit: string)`, `random()`, `stillOf(path)` (cached still path for a video, starting the ffmpeg job if missing; the file itself otherwise), `readonly property string current` (from `~/.cache/current_wallpaper_source`), signal `failed(message)`, signal `done(path)`; `rematugen()` re-runs the matugen step on `~/.cache/current_wallpaper` with the current mode. Steps run in order in one queued `Process` chain; the still for a video is `ffmpeg -ss 0 -i <file> -frames:v 1 <cache>/stills/<md5(path)>.jpg`.
- Modify: `components/wallpaper/Main.qml` (IPC `set(name)`: a path, or a name in the active profile's folder; `random()`; `current()`; a `Connections` on `Settings.scheme` → `Wallpaper.rematugen()` — guarded so it doesn't fire at startup), `docs/components/wallpaper.md`

- [ ] **Step 1:** No new pure logic (Task 1 `commandFor`).
- [ ] **Step 2:** tests + smoke; live in an isolated instance with `wallpaperCommand` = `echo {fit} {} >> $D/set.log` and `PATH` without matugen first: `ipc call wallpaper set "<a file with a space and ' in its name>"` logs one quoted path and `crop`; the two `~/.cache/current_wallpaper*` symlinks point at the file — run this check with `HOME` (not just the XDG dirs) pointed at the scratch dir in the wrapper, so the real symlinks are never touched; a command `false` → `failed` message logged, no symlinks changed. Then once with real matugen only if the user agreed (controller asks); otherwise verify the matugen command line by logging it.
- [ ] **Step 3:** Commit `feat: set wallpapers through the user's command and matugen`.

### Task 4: Folder and Favourites sources

**Files:**
- Create: `services/WallpaperFolder.qml` — `items` for the active profile's folder: `[{ path, name, mtime, size, kind: "image"|"animated"|"video" }]` via `find <folder> -maxdepth 1 -type f -printf '%p\t%T@\t%s\n'` (re-read on profile change, on open, and on a `inotifywait`-free file watch: re-list when the picker opens), sorted with `sortItems`; `error` `"missing"|"empty"|""`; `favourites` = items whose path is favourited in the active profile. Colour sort computes hues lazily with `ffmpeg -i f -vf scale=1:1 -f rawvideo -pix_fmt rgb24 -` and caches them in `hues.json` keyed `path|mtime`.
- Modify: `docs/components/wallpaper.md`

- [ ] **Step 1:** No new pure logic.
- [ ] **Step 2:** tests + smoke; live: a scratch profile folder with 3 images (+ one with a space in its name) lists them in name/newest/colour order (temporary IPC dump, removed before commit); a missing folder → `error "missing"`; an empty one → `"empty"`; colour sort's second run reads hues from the cache (no ffmpeg processes — check with `pgrep ffmpeg` during it).
- [ ] **Step 3:** Commit `feat: wallpaper folder and favourites sources`.

### Task 5: The picker window — Flat style, bars, backdrop, keys

**Files:**
- Create: `components/wallpaper/{PickerWindow.qml, Backdrop.qml, TopBar.qml, BottomBar.qml, Carousel.qml, Card.qml, FitMenu.qml, KeysHelp.qml}`, `services/lib/carousel.js` (+ `tests/tst_carousel.qml`)
- Modify: `components/wallpaper/{Main.qml, qmldir}`, `docs/components/wallpaper.md`

**Interfaces:**
- `carousel.js`: `place(style, d, w)` → `{ x, y, z, scale, rotY, rot, opacity, dim }` for a card at offset `d` from the middle and card width `w`; this task implements `"flat"` (scales `[1, .62, .42]`, opacity `1 - |d|·.22`, hidden beyond |d| 2) and returns the flat result for unknown styles. `visible(style, d)` → bool.
- `PickerWindow`: full-screen `PanelWindow` on the focused monitor, namespace `vesta-wallpaper`, `WlrKeyboardFocus.Exclusive` while `WallpaperPanel.open`, `ModeSurface { kind: "panel" }`, `Linger`. Shows `Backdrop` (current item drawn with its Fit: fill → `PreserveAspectCrop`, fit → `PreserveAspectFit` on black, stretch → `Stretch`, center → unscaled centred on black; `AnimatedImage` for animated; video → still) dimmed by ~35 %, `TopBar` (profile name ▾, source tabs, search field, gear — inert until Tasks 7–10), `Carousel`, `BottomBar` (name · resolution, heart, `FitMenu`, Keep, Set).
- `Card`: draws a preview fitted inside (never cropped): local → `Image { sourceSize.width: 512; fillMode: PreserveAspectFit; asynchronous: true }`.
- Keys per Global Constraints (K, P, /, Tab wired as later tasks land: they call functions that exist as no-ops until then); `?` toggles `KeysHelp`.
- `FitMenu`: Fill / Fit / Stretch / Center; when `wallpaperCommand` has no `{fit}`, it shows the hint "Your wallpaper command has no {fit}, so this only changes the preview".
- Videos: the backdrop and card use the still from `Wallpaper.stillOf(path)` (Task 3's ffmpeg still, exposed as a function returning the cached path or `""` while it's made).

- [ ] **Step 1: Tests** `tst_carousel.qml`: `test_flatMiddle` (`place("flat",0,w)` scale 1, opacity 1, x 0); `test_flatSides` (d ±1 symmetric x, scale .62); `test_flatHidden` (`visible("flat",3)` false); `test_unknownStyleIsFlat`.
- [ ] **Step 2:** FAIL. **Step 3:** implement. **Step 4:** tests + smoke; live: `ipc call wallpaper toggle` opens over the screen with the Folder source; ←/→ move, the backdrop follows with the item's Fit; changing Fit in the menu changes the backdrop and is remembered after reopen; Enter on a test command logs the set; Esc closes; letters typed into search don't move or favourite. Screenshots with `grim`.
- [ ] **Step 5:** Commit `feat: wallpaper picker window, flat carousel and keys`.

### Task 6: The other styles and the mini strip

**Files:**
- Modify: `services/lib/carousel.js` (+ `cover`, `arc`, `deck`, `slices`; `slices(n, widthTotal, current)` → per-slice `{ x, width, open }` with one wide slice and narrow others, slant fixed), `tests/tst_carousel.qml`, `components/wallpaper/{Carousel.qml, Card.qml, qmldir}`; create `components/wallpaper/MiniStrip.qml`
- Values from the approved mockup (`.superpowers/brainstorm/169135-1793016385/content/picker-styles.html`, `STYLES`): cover — x `sign(d)·(130+|d|·75)`, z `-|d|·80`, rotY `-sign(d)·55°`, opacity `1-|d|·.15`; arc — x `d·150`, y `d²·18`, rot `d·16°`, scale `[1,.7,.5]`; deck — x `d·46`, y `-|d|·8`, rot `d·4°`, scale `1-|d|·.08`, dim for d≠0; slices — 7 visible, narrow 70, wide 420, slant 40 (scale to screen width).
- Opened slice and every card show the whole image; narrow slices crop (they're parts by design). `MiniStrip` (when `miniStrip`) shows every loaded item small, current outlined, scrolled to keep current in view; click jumps.

- [ ] **Step 1: Tests**: `test_coverSymmetric`, `test_arcCurve` (y grows with |d|), `test_deckStacks` (z decreases with |d|), `test_slicesOneWide` (exactly one `open`, widths sum ≤ total).
- [ ] **Step 2:** FAIL. **Step 3:** implement. **Step 4:** tests + smoke; live: each style via a hand edit of `style` (applies live), mini strip toggled, screenshots of all five.
- [ ] **Step 5:** Commit `feat: carousel styles and mini strip`.

### Task 7: Profiles, Keep, favourites in the picker

**Files:**
- Create: `components/wallpaper/{ProfileMenu.qml, KeepMenu.qml}`; Modify `TopBar.qml`, `BottomBar.qml`, `PickerWindow.qml`, `services/Wallpaper.qml` (+ `keep(item, profileName)`: local → `cp -n`; remote → `curl -fL --max-time 120 -o <tmp> url && mv -n`; uses `keepPlan` first; signal `kept(name, profile)` / `failed`), `docs/components/wallpaper.md`

- [ ] **Step 1:** No new pure logic (Task 1 `keepPlan`, `profileOps`).
- [ ] **Step 2:** tests + smoke; live in scratch: two profiles with scratch folders; P switches profile (folder list changes, remembered after restart); K with one other profile copies straight there; with three opens the menu; Keep of a name that exists → "already kept", file untouched (`md5sum` before/after); F hearts per profile (heart off in the other profile).
- [ ] **Step 3:** Commit `feat: wallpaper profiles, keep and favourites`.

### Task 8: Wallhaven

**Files:**
- Create: `services/Wallhaven.qml` (`search(query)`, `more()`, `items`, `loading`, `error`, `lastPage`, seed kept across pages; `curl -fsS --max-time 20`), Modify `components/wallpaper/{Carousel.qml (call more() within 5 of the end), Card.qml (remote thumb URL), TopBar.qml (source tab + search)}`, `services/Wallpaper.qml` (remote set: download into the active folder first, under `name`, then set; favourite of a remote item downloads first), `docs/components/wallpaper.md`

- [ ] **Step 1:** No new pure logic (Task 1).
- [ ] **Step 2:** tests + smoke; live (real network, no API key in the scratch settings): Wallhaven tab loads top-list thumbs; nearing the end loads page 2; `/` + "mountain" + Enter searches; Set (with the echo command) downloads into the scratch folder then logs the set; no network (`--max-time` hit by pointing at an unroutable host via a temporary override) → message, browsing the folder still works.
- [ ] **Step 3:** Commit `feat: wallhaven source`.

### Task 9: GitHub repos

**Files:**
- Create: `services/GithubWallpapers.qml` (per repo: load cached list from `github/<owner>__<repo>.json`; `refresh(repo)` = one `curl` of `githubTreeUrl` with token header when set, parse, write cache only on success; `folders`, `items(folder, query)`, `error`; `preview(item)` → cached path or starts one download (max 3 at a time) `curl` → `ffmpeg -vf scale=512:-1` → `previews/<md5(url)>.jpg`, temp file deleted), Modify `components/wallpaper/{TopBar.qml (repo + folder chooser, refresh button), Card.qml}`, `services/Wallpaper.qml` (remote set/keep/favourite for GitHub items via `rawUrl`, downloading into the active folder first, as for Wallhaven), `docs/components/wallpaper.md`

- [ ] **Step 1:** No new pure logic (Task 1).
- [ ] **Step 2:** tests + smoke; live: add `Static91/Wallpaper-Collection` pinned to `Desktop Wallpapers` in scratch settings; first open with no cache shows "Refresh to list this repo" (no request made — check with a log line); refresh lists it (one request), folders appear; scrolling makes previews (cache files appear, temp files don't remain); reopening makes no request; a bad repo `nobody/nothing-here` → "not found" message, cache untouched. If GitHub rate-limits the dev machine (60/h), report it and test with the saved fixture instead.
- [ ] **Step 3:** Commit `feat: github wallpaper repos`.

### Task 10: Settings view and the Settings window entry

**Files:**
- Create: `components/wallpaper/SettingsView.qml` (profiles: add/rename/remove/folder; style; mini strip; sort; default fit; close on set; wallpaper command; Wallhaven key + filters; GitHub repos add/remove/pin folder + token) — opened by the gear or `WallpaperPanel.view === "settings"`; it reuses no Settings-component widgets (own small rows in `components/wallpaper/`).
- Modify: `components/settings/SettingsWindow.qml` (+ page entry `wallpaper` / "Wallpaper", shown when `Registry.components` has `"wallpaper"`; selecting it calls `SettingsPanel.close(); WallpaperPanel.show("settings")` and doesn't change the page), `docs/components/wallpaper.md`, `docs/components/settings.md`

- [ ] **Step 1:** No new pure logic (Task 1 `profileOps`, `normalize`).
- [ ] **Step 2:** tests + smoke; live: every setting written from the view appears normalised in `wallpaper.json`; removing the last profile is refused with a message; removing a profile leaves its folder; the Settings window's Wallpaper entry opens the picker on its settings view.
- [ ] **Step 3:** Commit `feat: wallpaper settings view`.

### Task 11: Vesta palette templates and docs

**Files:**
- Create: `extras/matugen/vesta-dark.json`, `extras/matugen/vesta-light.json` (eight roles from `colors.<role>.dark.hex` / `.light.hex`: base ← `surface`, surface ← `surface_container_high`, overlay ← `surface_container_highest`, text ← `on_surface`, subtext ← `on_surface_variant`, accent ← `primary`, onAccent ← `on_primary`, urgent ← `error`)
- Modify: `docs/components/wallpaper.md` (the two `config.toml` entries with output paths `~/.cache/vesta/palette-dark.json` / `palette-light.json`; the SUPER+W bind line `hl.bind("SUPER + W", hl.dsp.exec_cmd("qs -c vesta ipc call wallpaper toggle"))`; removing the old picker's autostart; video note: `awww` doesn't play video, use an `mpvpaper` command), `docs/core.md` (Theme: palette written by matugen templates), README

- [ ] **Step 1:** Render both templates with `matugen image <a wallpaper> --dry-run`-equivalent into scratch (matugen 4.2: use a scratch `config.toml` with only these two templates and `output_path` in scratch, run `matugen -c <scratch config> image <file> -m dark`); both outputs pass `P.validate` (check with a one-off qmltestrunner test against the scratch files, or `jq` that the eight keys are `#rrggbb`).
- [ ] **Step 2:** tests + smoke.
- [ ] **Step 3:** Commit `feat: vesta palette from matugen templates`.

**Not an implementer step:** editing the user's own `~/.config/matugen/config.toml` (add the two Vesta templates, remove `qs-wallpaperpicker` and `dunst`) and `templates/kitty-colors.conf` (`.default` → `.dark`, 55 places) — the controller does this with a backup, after the user confirms, once the branch is merged.

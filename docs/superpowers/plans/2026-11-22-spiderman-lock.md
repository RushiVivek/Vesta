# Spider-Man Lock Screen Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A pixel Night City Darwan theme `spider-man` with the Cosmic Invasion Spidey hanging from the top edge, a
Darwan `sprites import` modelled on font import, and Vesta switching to the theme, syncing its suit and importing the
sprites on install.

**Architecture:** There are two repos. In the Darwan fork (`~/Scripts/Others/darwan`), a `[sprites]` requirement in
`darwan.toml`, a root helper command `sprites-import` that takes a JSON header plus bytes over stdin (the same shape
as `sddm-apply`), and a CLI/TUI/GUI front end that reads the user's folder, all copy only the declared PNGs into
`themes/<id>/sprites/<suit>/`. The theme draws the raw 256×256 frames at one fixed place: in every hang and wave frame
of every suit, the top of the web sits at canvas point (129, 132), so the sway is already in the art. In Vesta
(`~/Scripts/Others/shells`), a new `ModeDef.lockSettings` map of `darwan set` pairs carries the suit, and `install.sh`
runs the import when the sheets are found.

**Tech Stack:** Rust (serde, toml, clap, tempfile, rustix), QML (Qt 6, Darwan theme kit), Bash. Vesta tests:
`scripts/test.sh`. Darwan tests: `just test`, `just lint`, `just check`.

**Spec:** `docs/superpowers/specs/2026-11-22-spiderman-lock-design.md` (Vesta repo). Approved mock:
`.superpowers/brainstorm/367650-1795282123/content/lock-night-v2.html` (gitignored, on this machine).

## Global Constraints

- Darwan work goes on branch `spider-man-lock` of the fork. Vesta work goes on branch `spiderman-lock`. Merge each
  with `git merge --no-ff`, never fast-forward.
- Review the staged diff before every commit (`git diff --cached`). End commit messages with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Never commit sprite frames or sheets. `themes/*/sprites/` is gitignored in the fork.
- Theme id `spider-man`, family `Pixel`. Suit ids are `slug(name)`, where `name` is the folder's `NN [X - Name]` text
  after the last ` - `, and `slug` is lowercase with runs of non-`[a-z0-9]` replaced by `-` and trimmed. That gives
  `default red orange yellow rivals black-suit negative-suit electroproof iron-spidey`. `00 [...]` is skipped. This is
  the same rule as Vesta's `modes/spiderman/sprites/build.py` `slug()`.
- Frames needed per suit (exact names, `.png`): `Selectscreenstart_00`…`_11`, `Selectscreen_00`…`_11`,
  `Spidersense_00_02_04_06_08`.
- Theme contract (`docs/theme-contract.md` in the fork): use the kit's `Ambient`, hide widgets with opacity, keep the
  password field focused, and **no always-running Timer under 100 ms**. Use native animations for frame stepping.
- Shake: about ±2 px for about 0.4 s, moving the scene but not Spidey. The user found the mock's ±4 px / 0.9 s too
  aggressive.
- No strand is drawn besides the web stub inside the frames.
- Don't touch Darwan's input gate (`plugin/inputgate.cpp`). Hover-to-wave works only while revealed.
- Live-test safety (Vesta memory): never inject keys into the lock; the hands-on lock check is the user's. Before a
  Vesta restart, check `pgrep -af 'quickshell|^qs '`, and restart with `setsid -f qs -c vesta -d`.

## Review Focus

1. **The user's folder has a suit with some frames missing** (a partial download). Expect that suit to be skipped with
   a named warning while the rest import. Covered in Task 3 (`suits_in` test).
2. **The installed theme already has sprites and the import runs again** (every Vesta reinstall). Expect no password
   prompt when nothing changed (`--skip-unchanged`), and a clean replace when something did, leaving no stale suits.
   Covered in Tasks 2 and 3.
3. **The chosen suit isn't imported, or no sprites are imported at all.** Expect a fallback to `default`, then to any
   imported suit, then no Spidey, with the rest of the lock working. Covered in Task 5 (`darwan check` with an empty
   `sprites/`).
4. **A hostile header for the root helper:** suit `../x`, a frame not in the manifest, a non-PNG, an oversized file, or
   a `sprites` path that is a symlink. All must be rejected before anything is written. Covered in Task 2.
5. **The Vesta figure isn't the Cosmic pack (Luka) or `switchSkin` is empty.** Expect Luka to set no suit, and an empty
   skin to set `default`. Covered in Task 6.

---

## Darwan fork (`~/Scripts/Others/darwan`)

### Task 1: Sprite requirement in the manifest, and the shared sprite rules

**Files:**
- Modify: `crates/darwan-core/src/manifest.rs` (add `sprites` to `Manifest`)
- Create: `crates/darwan-core/src/sprites.rs` (+ `pub mod sprites;` in `crates/darwan-core/src/lib.rs`)
- Modify: `crates/darwan-core/src/catalog.rs` (`Theme::missing_sprites`, `Theme::sprite_suits`)
- Modify: `crates/darwan-core/src/lint.rs` (frame names must be plain)
- Test: unit tests in `crates/darwan-core/src/sprites.rs` and `manifest.rs`

**Interfaces:**
- Produces:
  - `pub struct SpriteRequirement { pub source: String, pub license: String, #[serde(default)] pub url: String, pub frames: Vec<String> }`, with `deny_unknown_fields`.
    `Manifest.sprites: Option<SpriteRequirement>` is read from a `[sprites]` table.
  - `darwan_core::sprites::slug(text: &str) -> String`
  - `darwan_core::sprites::suit_of(folder_name: &str) -> Option<String>`: `"06 [Black - Black Suit]"` gives
    `Some("black-suit")`, `"00 [Placeholder]"` and `"misc"` give `None`.
  - `pub struct SourceSuit { pub id: String, pub dir: PathBuf }` and
    `darwan_core::sprites::suits_in(folder: &Path, frames: &[String]) -> (Vec<SourceSuit>, Vec<String>)`. The first
    vec holds suits that have every frame, sorted by folder name. The second holds warnings, one per skipped suit,
    naming the first missing frame.
  - `pub struct SpriteFile { pub suit: String, pub frame: String, pub size: u64 }`, plus
    `pub struct SpriteHeader { pub files: Vec<SpriteFile> }` (serde both ways). This is the helper stream's header.
  - `pub const SPRITE_DIR: &str = "sprites";`, `pub const MAX_SPRITE_BYTES: u64 = 1024 * 1024;`,
    `pub const MAX_SUITS: usize = 32;`
  - `Theme::sprite_suits(&self) -> Vec<String>`: the suit folders under `dir/sprites` holding every required frame.
    `Theme::missing_sprites(&self) -> bool`: the theme requires sprites and `sprite_suits()` is empty.

- [ ] **Step 1: Write failing tests**

```rust
#[test] fn suit_ids_follow_the_folder_names() {
    assert_eq!(suit_of("01 [Default]").as_deref(), Some("default"));
    assert_eq!(suit_of("06 [Black - Black Suit]").as_deref(), Some("black-suit"));
    assert_eq!(suit_of("09 [Gold - Iron Spidey]").as_deref(), Some("iron-spidey"));
    assert_eq!(suit_of("00 [Placeholder]"), None);
    assert_eq!(suit_of("Web.png"), None);
}
#[test] fn a_suit_missing_a_frame_is_skipped_with_a_warning() {
    // tempdir: "01 [Default]" has a.png b.png; "02 [Red]" has only a.png
    let (suits, warn) = suits_in(dir, &["a".into(), "b".into()]);
    assert_eq!(suits.iter().map(|s| s.id.as_str()).collect::<Vec<_>>(), ["default"]);
    assert!(warn[0].contains("02 [Red]") && warn[0].contains("b.png"));
}
#[test] fn manifest_reads_a_sprites_table_and_rejects_unknown_keys() {
    let m = Manifest::parse(BASE_TOML_PLUS_SPRITES).unwrap();
    assert_eq!(m.sprites.unwrap().frames, ["Selectscreen_00"]);
    assert!(Manifest::parse(BASE_TOML_PLUS_SPRITES_WITH_EXTRA_KEY).is_err());
}
```

- [ ] **Step 2: Run them and confirm they fail.** Run `cargo test -p darwan-core sprites`. Expected: they fail to
  compile because `suit_of`, `suits_in` and `sprites` don't exist yet.
- [ ] **Step 3: Implement** the items above. In `lint.rs`, a `[sprites]` frame that is empty or contains `/` or `.` is
  a problem: `sprite frame {:?} must be a plain name without extension`.
- [ ] **Step 4: Run** `cargo test -p darwan-core` and `just lint`. Expected: both pass.
- [ ] **Step 5: Commit** with the message `core: themes can require user-supplied sprites`.

### Task 2: Root helper `sprites-import`

**Files:**
- Modify: `crates/darwan-helper/src/lib.rs` (add `import_sprites`)
- Modify: `crates/darwan-helper/src/main.rs` (dispatch, USAGE line)
- Test: `crates/darwan-helper/src/tests.rs`

**Interfaces:**
- Consumes: `SpriteHeader`, `SPRITE_DIR`, `MAX_SPRITE_BYTES`, `MAX_SUITS` and `suit_of`'s slug rule (Task 1).
- Produces: `pub fn import_sprites(roots: &Roots, id: &str, input: &mut dyn BufRead) -> Result<String, String>`.
  The input is one JSON line holding a `SpriteHeader`, then each file's bytes in header order. Command line:
  `darwan-helper sprites-import <theme-id> < stream`.

Behaviour:
- `installed_theme(roots, id)`. Fail if the theme has no `[sprites]`.
- Check the whole header before writing anything:
  - each `suit` is non-empty, `[a-z0-9-]` only, with no leading `-`;
  - each `frame` is in the manifest list;
  - each `(suit, frame)` pair is unique;
  - each `size` is between 1 and `MAX_SPRITE_BYTES`;
  - there are at most `MAX_SUITS` suits;
  - every suit present carries every frame.
- Read each file. It must start with the PNG magic `\x89PNG\r\n\x1a\n`.
- Write into `dir/.sprites.new` (created fresh, mode 755). If `dir/sprites` exists it must be a real directory, not a
  symlink. Rename it to `.sprites.old`, rename `.new` to `sprites`, then remove `.old`. So a failed import leaves the
  old sprites in place, and a successful one leaves no stale suits.
- Returns `installed N suits for <id>: a, b, …`.

- [ ] **Step 1: Write failing tests** in `tests.rs`. Use a fixture theme with `[sprites] frames=["a","b"]`, added the
  way `font_import_accepts_only_a_declared_real_font` sets up its theme.

```rust
#[test] fn sprites_import_writes_declared_suits_and_replaces_old_ones() { /* import default+red, then default only: sprites/red is gone */ }
#[test] fn sprites_import_rejects_bad_headers_before_writing() {
    // each case: Err, and theme_dir/sprites unchanged
    // suit "../x"; suit "-a"; frame "c" (undeclared); frame "../a"; duplicate pair;
    // size 0; size MAX+1; a suit missing frame "b"; bytes not PNG; stream shorter than sizes
}
#[test] fn sprites_import_refuses_a_sprites_dir_that_is_a_symlink() {}
#[test] fn sprites_import_refuses_a_theme_without_a_sprites_requirement() {}
```

- [ ] **Step 2: Run** `cargo test -p darwan-helper sprites`. Expected: FAIL, because `import_sprites` doesn't exist.
- [ ] **Step 3: Implement** `import_sprites` and the `main.rs` arm `[cmd, id] if cmd == "sprites-import"`. Read stdin
  with an overall cap of `MAX_SUITS * frames * MAX_SPRITE_BYTES` plus the header.
- [ ] **Step 4: Run** `cargo test -p darwan-helper` and `just lint`. Expected: both pass.
- [ ] **Step 5: Commit** with the message `helper: sprites-import copies a theme's declared sprite frames`.

### Task 3: CLI `darwan sprites import`, plus show, doctor, completion and gitignore

**Files:**
- Create: `crates/darwan/src/sprites.rs`
- Modify: `crates/darwan/src/main.rs` (a `Sprites { Import { id, folder, skip_unchanged } }` subcommand next to `Font`)
- Modify: `crates/darwan/src/completion.rs` (`themes_needing_sprites`)
- Modify: `crates/darwan/src/doctor.rs`, `crates/darwan/src/settings_cmd.rs` (the `show` rows)
- Modify: `.gitignore` (`themes/*/sprites/`)
- Test: `crates/darwan-core/tests/themes.rs` (gitignore test), unit tests in `crates/darwan/src/sprites.rs`

**Interfaces:**
- Consumes: `suits_in`, `SpriteHeader`, `Theme::sprite_suits` (Task 1), helper command `sprites-import` (Task 2),
  `sddm::run_helper(args, stdin_bytes)`.
- Produces: `darwan sprites import <theme> <folder> [--skip-unchanged]`, and
  `pub fn up_to_date(theme_dir: &Path, suits: &[SourceSuit], frames: &[String]) -> bool`. That is true when
  `sprites/` holds exactly those suits and every file is byte-identical.

Behaviour:
- Reads files as the user and builds the stream: a header line, then bytes. Prints each `suits_in` warning to stderr.
- With no complete suit, it fails with `no complete suit in <folder> (each needs: …)`.
- With `--skip-unchanged` and `up_to_date`, it prints `<id>: sprites up to date` and exits 0 without running the
  helper.
- Messages follow `font.rs` (for example `"{id} bundles no sprites; nothing to import"` when there is no requirement).
- In a checkout (`DARWAN_DATA_DIR` set), no helper runs. Print `in a checkout, copy the frames into
  themes/<id>/sprites/<suit>/`, as the TUI says for fonts.
- `doctor`: one warning per theme with `missing_sprites()`, in the shape of the font warning, ending
  `` `darwan sprites import <id> <folder>` ``.
- `show`: a `sprites` row: `installed (default, red, …)` or `missing (licence; url)`.

- [ ] **Step 1: Write failing tests**
  - `every_sprite_folder_is_git_ignored` in `themes.rs`: every theme with `[sprites]` has `themes/*/sprites/` (or
    `themes/<id>/sprites/`) in `.gitignore`.
  - `up_to_date_is_true_only_for_identical_suits` in `sprites.rs`: it is false for an extra installed suit, a changed
    byte, or a missing suit.
- [ ] **Step 2: Run** `cargo test --workspace sprites` and `cargo test -p darwan-core --test themes`. Expected: FAIL.
- [ ] **Step 3: Implement** the CLI, `.gitignore`, completion, doctor and show.
- [ ] **Step 4: Run** `just test` and `just lint`. Expected: both pass.
- [ ] **Step 5: Commit** with the message `cli: darwan sprites import`.

### Task 4: TUI and GUI import

**Files:**
- Modify: `crates/darwan/src/tui/mod.rs` (a key next to `f`: `p`, or the nearest free letter, which must be named in
  the TUI's help/footer and in the README), `crates/darwan/src/tui/view.rs` (a "Sprites" section next to "Fonts")
- Modify: `crates/darwan-gui/src/model.rs` (`"sprites": { "license", "url", "suits": [...], "missing": bool }` or
  `null`, plus a chip "Needs sprites" if fonts have one), `crates/darwan-gui/qml/Inspector.qml` (a Sprites group with
  *Import…*, signal `importSprites()`), `crates/darwan-gui/qml/App.qml` (a `FolderDialog` that runs
  `["sprites","import",themeId,path]` through `app.run`, titled `Sprite folder for <id>`)

**Interfaces:**
- Consumes: `darwan sprites import` (Task 3), `Theme::sprite_suits`, `missing_sprites`.

- [ ] **Step 1:** Implement the TUI. The prompt is `Sprite folder for <id>`, expanding `~/` like the font prompt does.
  On Enter it runs `sprites import <id> <path>`. Without the helper, use the same checkout message as fonts.
- [ ] **Step 2:** Implement the GUI as above.
- [ ] **Step 3: Verify.** `just lint` and `just test` pass. `just tui`: the theme list shows the Sprites section for a
  `[sprites]` theme (use Task 5's theme, or a temporary manifest). `just gui`: the Inspector shows Sprites with
  *Import…*. These are visual checks; screenshot the GUI with `grim` if available.
- [ ] **Step 4: Commit** with the message `tui, gui: import a theme's sprites`.

### Task 5: The `spider-man` theme

**Files (all new, `themes/spider-man/`):**
- `darwan.toml`, `theme.conf`, `metadata.desktop`, `Main.qml`, `Spidey.qml`, `BackgroundVideo.qml` (copied from
  `pixel-night-city`)
- `font/PixelifySans-Bold.ttf`, `bg.mp4` (both copied byte-for-byte from `themes/pixel-night-city/`)
- `darwan/` (`just theme-kit spider-man`)
- `preview.jpg` (`darwan preview spider-man --shot`, 1280×720)
- README: a Sprites section next to Fonts, and an Acknowledgements row (wallpaper: MoeWalls "Night City Pixel", font:
  Pixelify Sans; sprites: Marvel Cosmic Invasion, Tribute Games / Marvel, ripped on The Spriters Resource, fan use,
  not affiliated).

**`darwan.toml`:** name `Spider-Man`, family `Pixel`, author `RushiVivek`, `background = "video"`,
`background_file = "bg.mp4"`. `[supports]`: `clock_format`, `date_format`, `background`, `colors`, `fonts =
["text","clock"]`, `motion`. `[sprites]`: source `Marvel Cosmic Invasion, Spider-Man (Tribute Games / Marvel), ripped
by The Spriters Resource`, license `Fan rip; personal, non-commercial use`, url = the Spriters Resource Cosmic Invasion
Spider-Man page (find the exact page; if unsure, use the site's game page), and frames = the 25 names from Global
Constraints. `[[option]] key="suit"`, label `Suit`, type enum, with the nine suit ids and their names (Default, Red,
Orange, Yellow, Rivals, Black Suit, Negative Suit, Electroproof, Iron Spidey). `theme.conf`: `suit=default`,
`clockFormat=24h`, `clockShowAmPm=false`, `colorText=#ffffff`, `colorAccent=#ff3b4e` (the minutes, the divider and the
underline).

**Layout (values from the approved mock, at screen width W and height H):**
- The clock sits at x 4%W, y 6%H, with text height about 15%H. Hours are in `text`, then a divider about 0.06em wide
  in `accent`, then minutes in `accent`.
- The date sits at x 4.3%W, y 24%H, about 2%H high, letter spacing 0.5em, colour `#cfd6ff`, uppercase.
- The login is centred horizontally, bottom 11%H. The user name is about 2.8%H, spacing 0.4em. The password underline
  is about 26%H wide, 3 px, `accent`. The hint is about 1.5%H.
- **Spidey** (`Spidey.qml`): scale `k = 0.27 * H / 91`, frames drawn at `256k`, `smooth: false`. The frame's top-left
  is at `x = 0.8W − 129k`, `y = −132k`, which pins the web top at (80%W, 0).
  - Spider-sense: the `Spidersense_00_02_04_06_08` image at the same canvas position, flipped vertically about the
    canvas centre, then moved down `130k`. It blinks on and off every frame step, over the still `Selectscreenstart_00`
    body. The wrong-password version is tinted red (`#ff3b3b`, via `Qt5Compat.GraphicalEffects ColorOverlay`, which
    the Pixel themes already import).
  - Frame source: `"sprites/" + suit + "/" + name + ".png"`. The suit comes from `config.suit`, then `default`.
    `Spidey.qml` hides itself when the frame `Image.status` is `Image.Error` (no sprites).
  - **Suit fallback:** QML can't list folders. If the chosen suit's first frame errors, try `default`, then hide. This
    is a deliberate narrowing of the spec's "then any imported suit": the CLI and Vesta keep `suit` on an imported
    one.

**Behaviour (spec table):**
- Hang: the `Selectscreenstart` frames loop at 90 ms (a `NumberAnimation` on `frame` from 0 to 12, duration 1080,
  infinite).
- Wave: the `Selectscreen` frames over 1200 ms, once. A `Timer` (interval random 8000–18000, re-armed after each wave)
  starts it. Hover starts it too, but only while `saver.wake > 0` (a `HoverHandler` on Spidey's visible body box) and
  only if no wave is playing.
- Reveal (when `saver.wake` goes from 0 towards 1): spider-sense for about 900 ms.
- Wrong password (`sddm.loginFailed`): red sense for about 900 ms, the hint shows `WRONG PASSWORD` in `#ff5a5a` for
  about 1600 ms, and the scene shakes about ±2 px for about 0.4 s (Spidey stays still).
- Hints: `PRESS ANY KEY` (shown only while revealed with an empty field, if at all, since ambient hides widgets),
  `ENTER TO UNLOCK` once typing.
- Login: copy `pixel-night-city`'s login and focus handling (`pwd`, `sddm.login`, `Timer` focus fix, user model). No
  session/power row on the lockscreen (`isQuickshell`). Under SDDM keep night-city's power row.
- `kit.reduceMotion`: Spidey still on `Selectscreenstart_00`, no shake, no wave timer.
- Unlock: no exit animation unless the windup path is easy. The spec leaves it to the builder.

- [ ] **Step 1:** Run `git checkout -b spider-man-lock` (if Task 1 hasn't already), then `just theme-kit spider-man`.
  Write the files.
- [ ] **Step 2: Verify without sprites.** Run `DARWAN_DATA_DIR=$PWD target/release/darwan check spider-man` (after
  `just build`). Expected: it passes (it loads, types the password and unlocks), and the lint reports no Timer
  problem.
- [ ] **Step 3: Verify with sprites in the checkout.** Copy the 25 frames of `01 [Default]` and
  `06 [Black - Black Suit]` into `themes/spider-man/sprites/<suit>/` (gitignored). Then run
  `DARWAN_DATA_DIR=$PWD target/release/darwan preview spider-man --shot` and look at the shot. Spidey should be at the
  top right, web top at the edge, at about the size in the mock. Run `darwan check spider-man` again (it passes). Run
  `darwan set spider-man.suit black-suit` with the checkout env and take another shot (the black suit shows).
- [ ] **Step 4:** Run `just test`, `just lint` and `just check` (every theme). Expected: all pass. `git status` shows
  no `sprites/` files.
- [ ] **Step 5: Commit** (theme + README) with the message `themes: spider-man, a pixel Night City lock with Spidey`.

Then merge the Darwan branch: `git checkout main && git merge --no-ff spider-man-lock`. The user installs it with
`just install`, which needs their password, so ask them to run `! just install` from the fork.

## Vesta (`~/Scripts/Others/shells`)

### Task 6: `lockSettings`, and the Spider-Man lock theme and suit

**Files:**
- Modify: `core/ModeDef.qml` (add `property var lockSettings: ({})` under `lockTheme`, with a comment:
  `darwan set` key → value pairs applied with lockTheme)
- Modify: `core/lib/modes.js` (add `lockCommands`)
- Modify: `core/Hypr.qml:115-147` (`applyLockTheme` runs `M.lockCommands`; re-apply on the current def's
  `lockSettings` change)
- Modify: `modes/spiderman/ModePack.qml` (`lockTheme: "spider-man"`, `lockSettings`)
- Test: `tests/tst_modes.qml`, `tests/tst_spiderman.qml`

**Interfaces:**
- Produces: `M.lockCommands(def) -> Array<Array<string>>`. It returns `[]` for no def or an empty `lockTheme`.
  Otherwise it returns `["darwan","set","lock.theme",theme]`, followed by `["darwan","set",k,v]` for each
  `lockSettings` entry, in key order.
- Spider-Man `lockSettings`: `(Settings.switchFigure || "cosmic") === "cosmic" ? { "spider-man.suit":
  Settings.switchSkin || "default" } : ({})`.

- [ ] **Step 1: Write failing tests**

```js
// tst_modes.qml
function test_lockCommandsNone() { compare(M.lockCommands({ lockTheme: "" }), []); compare(M.lockCommands(undefined), []); }
function test_lockCommandsThemeThenSettings() {
    compare(M.lockCommands({ lockTheme: "spider-man", lockSettings: { "spider-man.suit": "black-suit" } }),
            [["darwan","set","lock.theme","spider-man"], ["darwan","set","spider-man.suit","black-suit"]]);
}
```

  In `tst_spiderman.qml`, the pack's `lockTheme` is `"spider-man"`, and `lockSettings` for these cases:
  - figure `cosmic`, skin `black-suit`: `{ "spider-man.suit": "black-suit" }`
  - figure `""`, skin `""`: `{ "spider-man.suit": "default" }`
  - figure `luka`: `{}`

  Use whatever Settings stub `tst_spiderman.qml` already uses.
- [ ] **Step 2: Run** `scripts/test.sh`. Expected: the new tests fail.
- [ ] **Step 3: Implement.** In `Hypr.qml`, `applyLockTheme(mode)` runs each command from `M.lockCommands(Mode.defs[mode])`
  through `run()`. Add a `Connections` on `Mode.defs[Mode.current]` (or a binding on its `lockSettings`) that re-runs
  `applyLockTheme(Mode.current)` when it changes while `Mode.ready`. Keep the Normal `normalLockTheme` connection.
- [ ] **Step 4: Run** `scripts/test.sh`. Expected: everything passes.
- [ ] **Step 5: Commit** with the message `feat(spiderman): lock uses the spider-man Darwan theme in Spidey's suit`.

### Task 7: Install imports the sprites into Darwan

**Files:**
- Create: `modes/spiderman/lock-sprites.sh`
- Modify: `install.sh` (after the cursor block: for each installed mode, run `modes/<m>/lock-sprites.sh` from the repo
  if it exists and is executable)
- Test: `tests/install_test.sh`

**Interfaces:**
- `lock-sprites.sh` takes no arguments. It reads `$HOME/Pictures`.
  - If `darwan` isn't on PATH, it exits 0 silently.
  - Otherwise it finds the sheets folder: the parent of the first `Web.png` under `~/Pictures` whose path contains
    `Marvel Cosmic Invasion` (the same rule as `build.py`). With none, it prints `lock: no Cosmic Invasion sheets in
    ~/Pictures, Spidey won't be on the lock` and exits 0.
  - With sheets, it runs `darwan sprites import spider-man "$dir" --skip-unchanged`. On failure it prints `lock:
    couldn't import Spidey's sprites (…)` and exits 0. Install never fails because of this.

- [ ] **Step 1: Write failing tests** in `install_test.sh`. At the top, put a stub `darwan` first on PATH for every
  install in the file. It appends `"$*"` to `$stub_log`, so no install test ever calls the real Darwan or pkexec. Then:
  - with `HOME=$(mktemp -d)` holding `Pictures/X/Marvel Cosmic Invasion/Spider-Man/Web.png`, `--modes spiderman`
    makes the log equal `sprites import spider-man $HOME/Pictures/X/Marvel Cosmic Invasion/Spider-Man
    --skip-unchanged`;
  - with no sheets, the log is empty and install exits 0;
  - `--modes normal` gives an empty log;
  - a stub `darwan` that exits 1 still lets install exit 0.
- [ ] **Step 2: Run** `bash tests/install_test.sh`. Expected: FAIL.
- [ ] **Step 3: Implement** `lock-sprites.sh` (`chmod +x`) and the `install.sh` loop.
- [ ] **Step 4: Run** `scripts/test.sh`. Expected: everything passes.
- [ ] **Step 5: Commit** with the message `feat(spiderman): install imports Spidey's lock sprites into Darwan`.

### Task 8: Docs, install and live check

**Files:**
- Modify: `docs/modes/spiderman.md` (a Lock screen section: the theme, suit sync, the import and its command, the
  original video tip). Add a row to `README.md` if it lists mode features.

- [ ] **Step 1:** Write the docs. Commit with the message `docs(spiderman): the lock screen`.
- [ ] **Step 2:** Check the fork's merged `main` is installed (`darwan sprites --help` works and `darwan list | grep
  spider-man`). If not, ask the user to run `! just install` in `~/Scripts/Others/darwan`.
- [ ] **Step 3:** Run `./install.sh --no-deps` (all components, per memory). It runs the import, which shows one pkexec
  prompt to the user. Expected output: `installed 9 suits for spider-man: …`. A second `./install.sh --no-deps`
  prints `sprites up to date`, with no prompt.
- [ ] **Step 4:** Run `darwan set spider-man.background "$HOME/Videos/Live wallpapers/night-city-pixel-moewalls-com.mp4"`.
  Restart Vesta cleanly (check pgrep first; `setsid -f qs -c vesta -d`). With Spider-Man the current mode, check that
  `darwan get lock.theme` is `spider-man` and `darwan get spider-man.suit` equals `Settings.switchSkin`. Change the
  skin in Settings → Look and confirm the suit follows. Switch to Normal and confirm `lock.theme` returns to the user's
  Normal theme.
- [ ] **Step 5:** Run `darwan preview spider-man` (a window, not the real lock) for a visual look, and take a
  screenshot.
- [ ] **Step 6:** Hand over to the user for the real lock: lock, watch the rest and wave, move the mouse
  (spider-sense), type a wrong password (red sense, gentle shake), hover Spidey while revealed (wave), then unlock.
  Then finish the branch with superpowers:finishing-a-development-branch (`--no-ff` merge).

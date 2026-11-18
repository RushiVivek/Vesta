# Spider-Man window frames (image borders)

Round 6 of Spider-Man mode (spec `2026-11-09-spider-man-mode-design.md`,
"Hyprland borders"): in Spider-Man mode, application windows get comic
frames drawn from a PNG by the **imgborders** Hyprland plugin.

## Why

A mode must restyle everything on screen; plain 3 px borders are the last
thing that still looks like Normal around the user's windows.

## Goals

- Two frames, chosen in Settings and remembered per mode:
  - **Ink panel**: black ink line, white page gutter, hard shadow down-right.
  - **Brush**: wobbly hand-inked line, a broken second line outside, with a
    thin white outer edge so it reads on dark wallpapers.
  - plus **None**.
- The frame goes on every open window when entering the mode or changing
  the choice, and is gone after leaving the mode.

## Non-goals

- Shipping or installing the plugin. It's optional; without it the mode
  keeps its plain red/black borders.
- Frames on fullscreen windows (the plugin doesn't draw them).
- A different image for the focused window (the plugin draws one image for
  all windows). Focus stays shown by Hyprland's 3 px red border, which sits
  inside the frame.

## Anti-goals

- Editing `~/.config/hypr`.
- Frames that eat a lot of window space: each frame image is sized to its
  drawing (about 12–16 px per side), not a fixed 48 px.

## Approaches (user picked 1)

1. **Patch the plugin** so a live `hl.config` reaches open windows (it only
   listened to `config.reloaded`; live changes fire
   `config.props_refreshed`), and free the reserved space when the image is
   turned off. Vesta keeps applying modes live. *Picked.* For now the
   patch lives locally: `~/Scripts/Others/imgborders`, branch
   `vesta-live-config` (e54963c), installed with `hyprpm add` on that
   folder; sending it upstream is a later decision.
2. Leave the plugin as is: only windows opened after the switch get a frame.
   Breaks "nothing left over from Normal".
3. Make the user's `hyprland.lua` load Vesta's applied Lua and switch modes
   by full reloads. Reworks how every mode applies, for one plugin.

## Design

- **ModeDef.windowFrames** (new): a list of
  `{ id, name, image, sizes, insets }`; the first is the default; empty =
  the mode has no frames. Spider-Man lists `ink` and `brush`.
- **Settings.modeFrames** (new): `{ mode: id }`, like `modeCursors`;
  missing = the mode's first frame, `"none"` = off.
- **Hypr.luaOf(mode)** appends the chosen frame as
  `hl.config({ plugin = { imgborders = { image, sizes, insets } } })`,
  guarded so it runs only when imgborders is loaded
  (`hl.get_loaded_plugins()`). Leaving the mode is the existing reload,
  which clears it.
- A change to `Settings.modeFrames` re-applies the current mode's Lua the
  way a Motion speed change does (reload, then the mode's Lua again; a brief
  redraw of the frame is fine).
- **Settings → Look**: a "Window frame" choice row, shown only when the
  current mode has frames: its frames plus None.
- **Art**: `modes/spiderman/art/frames/frames.py` (run with `uv run`) draws
  both PNGs, committed next to it as original art. Edges tile, so every
  edge pattern repeats with the slice size.
- **Docs**: `docs/modes/spiderman.md` gets a Window frames section,
  including the optional plugin and the local patch.

## Proof

- Unit tests for the Lua built for: a frame chosen, the default, None, and a
  mode without frames.
- Live: on already-open windows, Ink panel → Brush → None, then leave the
  mode and come back.

## Left to the builder

- Exact line widths and the brush wobble, within the mockups the user liked.
- Where the frame Lua is built (a pure helper in `core/lib/` that the tests
  can reach is expected).

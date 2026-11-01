# Hot corners

Moving the pointer into a screen corner runs an action. Every screen gets all four corners.

Each corner is a 2x2 px surface (namespace `vesta-hotcorner`, overlay layer, no keyboard, no exclusive zone, so it never moves the bar or windows). It fires once when the pointer touches it and again only after the pointer has left and come back. The 2 px square does take the pointer while it is over it; anything further away is untouched.

## Setting them

`hotCorners` in `~/.config/vesta/settings.json` (or Settings > Overview): `{ topLeft, topRight, bottomLeft, bottomRight }`, each `{ action, arg }`. `{}` (the default) means top-left opens the focus view and the rest do nothing. Edits apply live.

Actions:

- `none`: nothing.
- `focus`, `grid`: open (or close) that overview view. Without the `overview` component they do nothing.
- `special`: toggle the special workspace named in `arg` (no `special:` prefix).
- `app`: bring forward the app named in `arg` (desktop entry id or class); if it has no window, start it.
- `command`: run `arg` with `sh -c`.

`special`, `app` and `command` need an `arg`; a corner without one is switched off.

## Fullscreen

Nothing fires while the screen's active workspace has a fullscreen window, so a game or video isn't interrupted by a stray touch.

## Known limits

While the overview is open its window covers the corners, so the corner can't close it; use Escape or a click. A drag from another app doesn't send hover to the surface in normal use, but this hasn't been tried by hand.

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

Nothing fires while the screen's active workspace has a fullscreen window (Super+Shift+F), so a game or video isn't interrupted by a stray touch. A maximised window (Super+F) doesn't count: the corners still work over it.

## Views

A corner set to `focus` or `grid` toggles: touching it again closes the view. It stays at one fire per touch because the pointer must be away for 300 ms before the corner re-arms. While a view is open its input region leaves the four corner squares out, so touching the corner again closes it (and a view closing under a resting pointer does not reopen).

## Install

`./install.sh --components hotcorners` works on its own. Without the `overview` component the `focus` and `grid` actions are not offered in Settings and do nothing; the other actions work.

## Known limits

- A corner on an edge shared with another monitor can probably be crossed into the neighbouring screen without touching it. This is a guess; it has not been measured.
- The corners cannot tell a held mouse button. Dragging something into a corner and letting go there will probably fire the corner on release. This is likely behaviour, not yet measured.

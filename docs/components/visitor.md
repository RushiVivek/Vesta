# Visitor

Now and then the current mode's figure drops in over the screen for a few seconds, then leaves. In Spider-Man mode, Spidey drops upside down out of the bar on his web, hangs, waves, and reels back up. A mode that sets no visitor (Normal, Debug) never gets visits.

Once a minute Vesta rolls the dice: with chance **Visits** (Settings → Look, 0–50 % per minute, default 10 %; `visitChance` in `settings.json`, 0–0.5) a visit starts on the focused monitor, at a random point between 10 % and 90 % of its width. At 10 % that's about one visit every ten minutes. Visits are separate from "Shows up on panels" (`figureChance`).

He uses your figure, skin and size (the Figure rows in Settings → Look) and Motion speed. Clicks and the pointer pass straight through him, and he never takes focus. He's drawn below the bar when the bar is at the top, so he drops out of it; with the bar at the bottom he drops from the screen's top edge.

## When he never comes

- The mode has no visitor.
- Reduce motion is on, or Visits is 0.
- The picked figure set has no hanging frames (`roles.hang` in its `frames.json`: Luka's set has none), or no figures are built.
- A visit is already playing.
- No input for a minute (away, screensaver or locked).
- The focused monitor's workspace has a fullscreen window (a maximised one doesn't count). He'd be hidden under it anyway, and staying unmapped keeps direct scanout for games.
- A workspace switch started under 1.5 s ago. A switch starting during a visit makes him leave at once (the visit's last move, from where he is), so there's never two of him.

## IPC

`qs -c vesta ipc call visitor visit` starts a visit now. It skips only the dice: every rule above still holds.

## Adding a visitor to a mode

Set `visitor` in the mode's `ModePack` to a list of `SpriteMove` Components, played in order (see the sprite engine in [core](../core.md)). The last one is also how he leaves early. Each move is asked with the context `c`:

- `w`, `h`: the screen.
- `topInset`: where the free screen starts (under a top bar, else 0). Drawing is clipped to below it.
- `x`: this visit's web x.
- `scale`: screen px per sprite px.
- `roles`, `rotate`, `metric(n)`: the figure's `frames.json` (`metric` gives `{ w, h, hx, hy, tx }`; `tx` is the x of the frame's topmost visible pixel, the end of a hanging figure's web).
- `t0`, `start`: when this move started and the pose then (null at the very start).

Times are ms from the start of the visit, at Motion speed. A pose with `by: "top"` places the frame's `(tx, 0)` at `(x, y)`. Spider-Man's moves are in `modes/spiderman/visit/`.

## Install

`./install.sh --components visitor` works on its own; it needs a mode with a visitor and built figures to show anything.

Code: `components/visitor/` (`Main.qml` the roll and the windows, `Visitor.qml` the player, `lib/visit.js` the rules). Tests: `tests/tst_visitor.qml`.

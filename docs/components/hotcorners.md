# Hot corners

Moving the pointer into a screen corner runs an action: open the overview, a grid, a special workspace, an app or a command. The `hotcorners` component is only a stub so far; the corners are set up together with the overview's views.

Its setting is `hotCorners` in `~/.config/vesta/settings.json`: `{ topLeft, topRight, bottomLeft, bottomRight }`, each `{ action, arg }`. `{}` (the default) means the defaults. Actions are `none`, `focus`, `grid`, `special`, `app` and `command`; the last three need an `arg`, and a corner without one is switched off.

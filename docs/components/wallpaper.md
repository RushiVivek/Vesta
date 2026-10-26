# Wallpaper

A wallpaper picker. This is the skeleton: settings, state and the open/close
service exist, the window follows in later steps.

```sh
qs -c vesta ipc call wallpaper toggle
```

## Settings

`~/.config/vesta/wallpaper.json`, written with its defaults on first run.
Hand edits apply live; anything invalid is replaced by its default in memory
and the file is cleaned the next time Vesta writes it. Keys: `profiles`,
`activeProfile`, `style`, `miniStrip`, `sort`, `wallpaperCommand`,
`defaultFit`, `closeOnSet`, `wallhavenApiKey`, `wallhaven`, `githubRepos`,
`githubToken`.

## State

`~/.local/state/vesta/wallpaper-favourites.json` (`{ profile: [path…] }`) and
`wallpaper-fits.json` (`{ path: fit }`).

## Uses

`WallpaperSettings`, `WallpaperState`, `WallpaperPanel` (all in `services/`);
the decisions are in `services/lib/wallpaper.js`, tested in
`tests/tst_wallpaper.qml`.

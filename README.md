# Vesta

A Quickshell desktop shell for Hyprland with switchable modes: Normal now, with
Spider-Man, Sekiro, Iron Man and Percy Jackson to come. Modes change how the
desktop moves and feels, not just its colours. Every part installs on its own.

Named after Vesta, the Roman goddess of the hearth and home: the desktop is where you live.

Design: [`docs/superpowers/specs/2026-10-23-multimode-shell-design.md`](docs/superpowers/specs/2026-10-23-multimode-shell-design.md) ·
how it fits together: [`docs/core.md`](docs/core.md) · components: [`docs/components/`](docs/components/) · every IPC command and bind: [`docs/ipc.md`](docs/ipc.md)

## Install

Needs Hyprland (Lua config) and an Arch-based system (dependencies come from `pacman`; the few AUR ones, like `darwan-bin` for the `idle` component, through `paru` or `yay` when the command isn't already there).

```sh
./install.sh                          # everything
./install.sh --components bar         # only the bar
./install.sh --components bar,settings # several parts: bar, notifications, osd, quicksettings, idle, settings, wallpaper, overview, hotcorners, power, launcher, sysmon, phone, specials, visitor
./install.sh --modes normal           # pick modes (Normal is always included)
./install.sh --dest DIR --no-deps     # somewhere else, without installing packages
```

It installs to `~/.config/quickshell/vesta`. Run it with `qs -c vesta`, e.g. from
your Hyprland autostart. Reinstalling with fewer parts removes the ones you dropped.

## Use

```sh
qs -c vesta ipc call mode list
qs -c vesta ipc call mode set <mode>
```

Settings live in `~/.config/vesta/settings.json`. Edits apply immediately.

- `mode`: the active mode
- `normalPalette`: `"wallpaper"` or a palette family: catppuccin, gruvbox, monokai, nord, dracula, tokyo-night, rose-pine, everforest
- `scheme`: `"dark"` (default) or `"light"`
- `normalLockTheme`: the [Darwan](https://github.com/mah3uz/darwan) theme to lock with in Normal mode; `""` (default) leaves Darwan's own choice alone
- `nightLight`: night light (a warmer screen, needs `hyprsunset`) on or off
- Settings window (the `settings` component; see [`docs/components/settings.md`](docs/components/settings.md)): open it from the gear in quick settings or `qs -c vesta ipc call settings toggle`. Its keys: `motionSpeed`, `reduceMotion`, `barPosition`, `clock24h`, `clockSeconds`, `barLayout`, `notifPosition`, `notifTimeout`, `dndSchedule`, `dndFrom`, `dndTo`, `dndFullscreen`, `mutedApps`, `suspendCommand`, `hibernateCommand`, `nightLightTemp`, `nightLightSchedule`, `nightLightFrom`, `nightLightTo`, `hyprOverrides`
- Wallpaper picker (the `wallpaper` component; see [`docs/components/wallpaper.md`](docs/components/wallpaper.md)): its own settings live in `~/.config/vesta/wallpaper.json` (look, Wallhaven filters and GitHub repos per profile), favourites and per-wallpaper fits in `~/.local/state/vesta/`. `./install.sh --components wallpaper` installs it alone; `qs -c vesta ipc call wallpaper toggle` opens the picker. The `wallpaper` colours of `normalPalette` come from the matugen templates in `extras/matugen/` (setup in the doc)
- Overview and Alt+Tab (the `overview` component; see [`docs/components/overview.md`](docs/components/overview.md)): `overviewGridMode` (`"auto"` or `"fixed"`), `overviewGridCols`, `overviewGridRows`, `altTabScope` (`"all"` or `"workspace"`) and `hotCorners` (the `hotcorners` component; see [`docs/components/hotcorners.md`](docs/components/hotcorners.md)). `qs -c vesta ipc call overview focus` opens the focus view, `grid` the grid, `alttab` and `alttabBack` Alt+Tab; the guide has the Hyprland bind lines
- Special workspaces (the `specials` component; see [`docs/components/specials.md`](docs/components/specials.md)): `specialApps`, the background apps, `[{ name, command, class }]`. `qs -c vesta ipc call specials menu`, `scratchpad`, `toScratchpad`, `minimise`, `minimized`, `layouts` and `layoutsBack`; the guide has the bind lines
- Visits (the `visitor` component; see [`docs/components/visitor.md`](docs/components/visitor.md)): `visitChance`, the chance each minute that the mode's figure drops in (0–0.5). `qs -c vesta ipc call visitor visit` forces one
- idle and battery (the `idle` component; see [`docs/components/idle.md`](docs/components/idle.md)): `idleAcLock`, `idleBatteryLock`, `idleBatteryScreenOff`, `idleBatterySleep` (minutes, 0 = never), `idleSleepAction` and `lidAction` (`"suspend"` or `"hibernate"`), `smartCaffeineFullscreen`, `smartCaffeineMedia`, `batteryPowerSaverBelow`, `batteryLow`, `batteryCritical` (percent, 0 = never), `batteryCriticalAction` (`"hibernate"`, `"suspend"` or `"none"`)

## Lock screen

Vesta doesn't draw a lock screen. Locking (and the login screen) is left to
[Darwan](https://github.com/mah3uz/darwan); modes only tell it which theme to use
(and its settings: Spider-Man locks with Darwan's `spider-man` theme in Spidey's
current suit, see [`docs/modes/spiderman.md`](docs/modes/spiderman.md#the-lock-screen)).

## Develop

```sh
qs -p .              # run from the repo (everything loads, including the test-only "debug" mode)
scripts/test.sh      # unit tests + installer test
scripts/smoke.sh     # start the shell briefly and fail on QML errors
```

# Mantle

A Quickshell desktop shell for Hyprland with switchable modes: Normal now, with
Spider-Man, Sekiro, Iron Man and Percy Jackson to come. Modes change how the
desktop moves and feels, not just its colours. Every part installs on its own.

The name: a mantle is the layer under a planet's crust (it's a shell), and taking up
a mantle means stepping into a role, which is what switching modes does.

Design: [`docs/superpowers/specs/2026-10-23-multimode-shell-design.md`](docs/superpowers/specs/2026-10-23-multimode-shell-design.md) ·
how it fits together: [`docs/core.md`](docs/core.md) · components: [`docs/components/`](docs/components/)

## Install

Needs Hyprland (Lua config) and an Arch-based system (dependencies come from `pacman`).

```sh
./install.sh                          # everything
./install.sh --components bar         # only the bar
./install.sh --modes normal           # pick modes (Normal is always included)
./install.sh --dest DIR --no-deps     # somewhere else, without installing packages
```

It installs to `~/.config/quickshell/mantle`. Run it with `qs -c mantle`, e.g. from
your Hyprland autostart. Reinstalling with fewer parts removes the ones you dropped.

## Use

```sh
qs -c mantle ipc call mode list
qs -c mantle ipc call mode set <mode>
```

Settings live in `~/.config/mantle/settings.json`. Edits apply immediately.

- `mode`: the active mode
- `normalPalette`: `"wallpaper"` or a palette family: catppuccin, gruvbox, monokai, nord, dracula, tokyo-night, rose-pine, everforest
- `scheme`: `"dark"` (default) or `"light"`

## Develop

```sh
qs -p .              # run from the repo (everything loads, including the test-only "debug" mode)
scripts/test.sh      # unit tests + installer test
scripts/smoke.sh     # start the shell briefly and fail on QML errors
```

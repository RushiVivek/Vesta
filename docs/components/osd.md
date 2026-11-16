# OSD (volume, brightness and key popups)

A small popup, bottom-center on the monitor you're using, when you change volume or brightness, toggle the mic, Caps Lock or Num Lock, or press a media key. It replaces swayosd. Holding a key keeps updating one popup rather than stacking new ones; it hides 1.5 s after the last press and never takes clicks.

## Commands

Point your Hyprland keybinds at these:

| Key | Command |
|---|---|
| Volume up / down | `qs -c vesta ipc call osd volumeUp` / `volumeDown` (±5 %) |
| Mute | `qs -c vesta ipc call osd volumeMute` |
| Mic mute | `qs -c vesta ipc call osd micMute` |
| Brightness up / down | `qs -c vesta ipc call osd brightnessUp` / `brightnessDown` (±5 %, never fully off) |
| Caps Lock / Num Lock | `qs -c vesta ipc call osd capsLock` / `numLock` (shows the new state; bind it to `CAPS + Caps_Lock` / `MOD2 + Num_Lock` with `release = true`: Hyprland counts the lock as held on its own key, and the lock only turns off on key-up) |
| Play/pause, next, previous, stop | `qs -c vesta ipc call osd playPause` / `next` / `previous` / `stop` |

## Files

`Main.qml` holds the commands; `Osd.qml` is the popup.

## Services used

`Audio` (volume, mic), `Brightness` (via `brightnessctl`), `LockKeys` (via `hyprctl devices -j`), `Media`, and the shared icons in `services/lib/icons.js`. Parsing is in `services/lib/osd.js` and unit-tested.

## How a mode hooks in

The popup is a `ModeSurface { kind: "popup" }`.

## Dependencies

`quickshell`, `brightnessctl`, `pipewire` (in `deps`).

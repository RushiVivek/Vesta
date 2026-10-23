# Notifications

Vesta is the desktop's notification server (it replaces dunst).

## Popups

Top-center on the monitor you're using, newest on top.

- **Left click** runs the notification's default action (usually brings the app forward).
- **Right click** dismisses it.
- Hovering pauses its timeout. Timeout: the app's own if it sets one, else 5 s; critical ones stay until dismissed.
- Under do-not-disturb only critical notifications pop up; everything is still recorded in history.

## Commands

```sh
qs -c vesta ipc call notifications dismissLatest
qs -c vesta ipc call notifications toggleHistory
qs -c vesta ipc call notifications toggleDnd
qs -c vesta ipc call notifications clearHistory
```

They exist only when this component is installed.

## Files

`Main.qml` puts it together and holds the commands. `Popups.qml` is the popup window; `Card.qml` draws one notification (shared with the history panel).

## Services used

`Notifs` (`services/Notifs.qml`): the server, live notifications, history (last 100, saved to `~/.local/state/vesta/notifications.json`), do-not-disturb, unread count. Its rules are in `services/lib/notifs.js` and unit-tested. `Theme` for colours and font.

## How a mode hooks in

Each popup is a `ModeSurface { kind: "popup" }`, so a mode's `popup` choreography decides how it appears (Spider-Man: yanked off by a web, later).

## Good to know

Live popups come straight from Quickshell's own model of tracked notifications, which updates one item at a time. A plain list rebuilt on every change would recreate every popup and restart its timeout, so busy moments would keep old popups up forever.

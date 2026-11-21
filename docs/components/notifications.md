# Notifications

Vesta is the desktop's notification server (it replaces dunst).

## Popups

Where `notifPosition` says (top-center by default; top/bottom left/right too) on the monitor you're using, newest nearest the screen edge.

- **Left click** runs the notification's default action and brings the app's window forward, switching to its workspace. Notifications without a default action are just closed; Vesta never runs another action (like "Delete") on a click.
- **Which window comes forward** (`services/AppFocus.qml`): apps can't focus themselves on Wayland without an activation token, which a click doesn't give them; when one tries, Hyprland marks that window urgent. So after a click Vesta focuses the window that turns urgent within 0.8 s (the exact one: the kitty window that sent it, among several); otherwise the most recently used window whose class matches the notification's desktop entry or app name (`org.kde.okular` also answers to "Okular"); otherwise it starts the app from its desktop entry, if the notification named one. Nothing matching: nothing happens.
- **Right click** dismisses the notification for good (the app is told). It stays in history as a record.
- The timeout and `dismissLatest` only hide the popup: the notification stays in history, still clickable while the app is running.
- Hovering pauses its timeout. Timeout: the app's own if it sets one, else `notifTimeout` (5 s); critical ones stay until dismissed.
- Quiet notifications skip the popup but are still recorded in history and counted unread: under do-not-disturb (by hand or on a schedule), from a muted app, or while a window is fullscreen, not just maximised (if asked). Critical ones always pop up.

## History panel

The bell in the bar opens it (or `toggleHistory`). It sits at the right next to the bar's edge (top or bottom; top when no bar is installed).

- Last 100 notifications, newest first, kept across reboots.
- Click one to run its action and bring its app forward. The action works while the app that sent it is still running, even after the popup is gone; after a restart of the shell, clicking an old entry only brings its app's window forward (by its app name).
- × removes one, "Clear all" empties it (both close the notifications for good), the bell at the top toggles do-not-disturb.
- Esc or clicking anywhere else closes it.

## Commands

```sh
qs -c vesta ipc call notifications dismissLatest
qs -c vesta ipc call notifications invokeLatest   # like clicking the newest one
qs -c vesta ipc call notifications toggleHistory
qs -c vesta ipc call notifications toggleDnd
qs -c vesta ipc call notifications clearHistory
```

They exist only when this component is installed.

## Files

`Main.qml` puts it together and holds the commands. `Popups.qml` is the popup window; `Card.qml` draws one notification (shared with the history panel). `HistoryPanel.qml` and `HistoryItem.qml` are the history.

## Services used

`Notifs` (`services/Notifs.qml`): the server, live notifications, history (last 100, saved to `~/.local/state/vesta/notifications.json`), do-not-disturb, unread count. Its rules are in `services/lib/notifs.js` and unit-tested. `Theme` for colours and font.

## How a mode hooks in

Each popup is a `ModeSurface { kind: "popup" }` and the history panel a `ModeSurface { kind: "panel" }`, so modes decide how they move (Spider-Man: popups get yanked, the panel hangs from a web).

## Good to know

Notifications stay live after their popup goes, until their history entry is removed (or falls off the 100) or the app closes them; that's what keeps history clicks working. Entries are matched to live notifications by a session key, because notification ids restart at 1 every time the server starts.


Live popups come straight from Quickshell's own model of tracked notifications, which updates one item at a time. A plain list rebuilt on every change would recreate every popup and restart its timeout, so busy moments would keep old popups up forever.

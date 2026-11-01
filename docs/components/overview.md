# Overview

The full guide comes with the component. These are the findings from the two spikes that decided how it is built.

## How Alt+Tab catches Alt

Use one bind and let the Alt+Tab window take the keyboard while it is open. No submap.

Paste into your Hyprland Lua (the IPC target name is final when the component lands):

```lua
hl.bind("ALT + TAB", hl.dsp.exec_cmd("qs -c vesta ipc call overview alttab"))
```

The window is a 1x1 transparent overlay layer. While Alt+Tab is open it asks for exclusive keyboard focus (`WlrKeyboardFocus.Exclusive`) and watches for Alt being released. When it closes, focus goes back to the window you were on.

What was measured (Alt+Tab simulated with a virtual keyboard, 20 presses each):

- Alt held about 110 ms or longer: Alt release seen 20 out of 20 times, every time the previous window kept focus. Same at 0.5 s,. A further 80 presses at 90 ms and longer had no misses.
- Pressing Tab again while Alt is held reaches the Hyprland bind (20 out of 20), not the window, so the bind can step the selection.
- A very fast flick, Alt down for about 60 ms or less, missed the release 19 times out of 20: Alt is already up before the window has focus, so it never sees the release. The window then stays open until you press any key. The fix to build in: the window treats any key press that arrives without Alt held as "Alt was released" and closes. That was tested and works.

The submap fallback (a release bind on `Alt_L`) does not work and is not needed. Hyprland does not fire a release bind for Alt once another key (Tab) was pressed while Alt was held. This was tried with `ALT_L`, `Alt_L`, `code:64`, `ignore_mods` and a catchall, in and out of a submap.

## Previews

Live window pictures come from `ScreencopyView { captureSource: toplevel.wayland }`, and they work for windows on other workspaces, but a hidden window is a still, not live.

- A window on the visible workspace is live and updates.
- A window on a hidden workspace shows a real picture, but it is the last frame it drew before it was hidden. A clock in a hidden terminal stayed frozen at the moment it was hidden, because Hyprland stops asking hidden windows to draw. Do not promise motion for other workspaces.
- A window that was never shown (opened silently on a hidden workspace) has no picture, so show an icon for it.
- `live: false` gives one still frame for every window, hidden ones included, and costs nothing while it is open.
- Create the preview views when the overview opens, not before. Views that were already open when their window got hidden went blank until they were recreated.
- Cost with 8 live views: about 10% of one core for the shell and about 8% for Hyprland. With `live: false` both stay near 0%. Use live only for the visible workspace and still for the rest.

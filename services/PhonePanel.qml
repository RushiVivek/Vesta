pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core
import "lib/phone.js" as P
import "lib/launcher.js" as L

// The phone's state: open in the middle (`centre`), docked on the right
// (`pinned`), put away while docked (`hidden`), holding the keyboard while
// docked (`focused`), and which `app` it shows. The rules for every key and
// button are in lib/phone.js; this applies them.
//
// Opening it in the middle, or giving the docked phone the keyboard, closes
// the other Vesta panels first and waits for them to go (`waiting`), like
// the launcher: Hyprland hands the keyboard to the window underneath when a
// keyboard-holding layer unmaps. When the docked phone lets go of the
// keyboard, the window it came from gets it back.
//
// Pinned, hidden and the monitor are kept in ~/.local/state/vesta/phone.json.
Singleton {
    id: root

    property bool centre: false
    property bool pinned: false
    property bool hidden: false
    property bool focused: false
    property string app: "home"
    // A screen inside the app ("" = its main one): Esc and back leave it
    // first. Kept here so pinning (which swaps windows) keeps it.
    property string sub: ""
    // The Clock app's tab, kept while the shell runs.
    property string clockTab: "alarms"
    // The Camera app's tab ("shot" or "record"), kept while the shell runs.
    property string cameraTab: "shot"
    // Whether the middle phone is still on screen (it fades out after
    // closing). Set by PhoneCentre; a screenshot waits for it to go.
    property bool centreDrawn: false
    // The monitor the docked phone sits on (its name when pinned).
    property string monitor: ""
    // The Music app's tab ("now" or "lyrics"), kept while the shell runs.
    property string musicTab: "now"
    // Open, but waiting for another panel to finish going.
    property bool waiting: false
    readonly property bool showing: centre && !waiting
    readonly property bool docked: pinned && !hidden
    property real closedAt: 0

    // The screen the docked phone is on: the one it was pinned on while
    // that's connected, else the focused one.
    readonly property string dockScreen: P.dockScreen(monitor, Quickshell.screens.map(s => s.name), Hyprland.focusedMonitor?.name ?? "")

    // The picture behind the home screen: the phone's own wallpaper for the
    // current mode if one is set, else the desktop's (a video's still
    // frame). Each mode keeps its own, so one set in Spider-Man stays there.
    // "" = none yet.
    readonly property string ownWallpaper: P.wallpaperFor(Settings.phoneWallpapers, Settings.phoneWallpaper, Mode.current)
    readonly property string wallpaper: {
        const own = ownWallpaper.replace(/^~(?=\/)/, Quickshell.env("HOME"));
        return Wallpaper.stillOf(own !== "" ? own : Wallpaper.current);
    }
    // Whether the wallpaper is darkened behind the icons, per mode.
    readonly property bool dim: P.dimFor(Settings.phoneDims, Mode.current)

    function setWallpaper(path: string) {
        Settings.phoneWallpapers = P.withMode(Settings.phoneWallpapers, Mode.current, path);
    }

    function setDim(on: bool) {
        Settings.phoneDims = P.withMode(Settings.phoneDims, Mode.current, on);
    }

    // The window that had the keyboard before the docked phone took it.
    property string prev: ""

    function state(): var {
        return { centre: centre, pinned: pinned, hidden: hidden, focused: focused, app: app, sub: sub };
    }

    // Why the centre phone shows or hides (P.centreReason), set before `centre`.
    property string centreReason: ""
    property bool closingOthers: false

    function apply(next: var, action: string) {
        // First: `waiting` below can already hide the middle phone.
        centreReason = P.centreReason(action);
        const opening = (next.centre && !centre) || (next.focused && !focused);
        if (opening) {
            const launcherWasOpen = LauncherPanel.view !== "";
            LauncherPanel.close();
            // closeOthers puts the phone away too: not this one, which is
            // what's opening (the middle phone going to the dock must
            // leave with its own reason, "dock").
            closingOthers = true;
            const others = LauncherPanel.closeOthers();
            closingOthers = false;
            waiting = others || L.mustWait(launcherWasOpen, LauncherPanel.closedAt, Date.now(), LauncherPanel.settleMs);
            if (waiting)
                settle.restart();
        }
        if (next.focused && !focused)
            prev = Windows.active;
        const lettingGo = focused && !next.focused;
        if (centre && !next.centre || lettingGo)
            closedAt = Date.now();
        if (next.pinned && !pinned)
            monitor = Hyprland.focusedMonitor?.name ?? "";

        centre = next.centre;
        pinned = next.pinned;
        hidden = next.hidden;
        focused = next.focused;
        app = next.app;
        sub = next.sub;

        if (lettingGo) {
            if (P.handsBack(action)) {
                // Once the phone has let go: Hyprland gives the keyboard to
                // the last window it had the moment the phone releases it,
                // even on another workspace, so ours must come after that.
                handBackTimer.target = backTarget();
                handBackTimer.workspace = Hyprland.focusedMonitor?.activeWorkspace?.id ?? 0;
                handBackTimer.restart();
            }
            prev = "";
        }
        save();
    }

    Timer {
        id: handBackTimer
        property string target: ""
        property int workspace: 0
        interval: 150
        onTriggered: {
            if (target !== "")
                Windows.focus(target);
            else if (workspace > 0 && (Hyprland.focusedMonitor?.activeWorkspace?.id ?? 0) !== workspace)
                // Nothing to give it to here (an empty workspace), and
                // Hyprland went back to the window it had: back to where you were.
                Hypr.dispatch("hl.dsp.focus({ workspace = " + workspace + " })");
        }
    }

    // The window the docked phone gives the keyboard back to (P.handBack):
    // the one it came from, unless you've switched workspace since.
    function backTarget(): string {
        const shown = Hyprland.monitors.values.map(m => m.activeWorkspace?.id ?? 0);
        return P.handBack(prev, Windows.list, shown, Windows.order);
    }

    function toggle() {
        // Same click-outside guard as PowerPanel: the key that opened it
        // arrives just after the grab cleared.
        if (!centre && !pinned && Date.now() - closedAt < 300)
            return;
        apply(P.toggle(state()), "toggle");
    }

    // Opens straight into `app` ("home", "music", "kdeconnect").
    function show(app: string) {
        // A bar click that just closed the phone (the click outside cleared
        // its grab) must not open it again.
        if (!centre && !pinned && Date.now() - closedAt < 300)
            return;
        apply(P.open(state(), app), "open");
    }

    // The docked phone was clicked: give it the keyboard, keep its place.
    function focus() {
        apply(P.focus(state()), "focus");
    }

    function close() {
        if (closingOthers)
            return;
        if (centre || focused)
            apply(P.close(state()), "close");
    }

    // Gets out of the way for a paste: the middle phone closes, the docked
    // one hands the keyboard back to the window it came from.
    function letGo() {
        apply(P.close(state()), "paste");
    }

    // Gets the middle phone off the screen, then calls `then` (at once if
    // it isn't there). For screenshots and recordings; a docked phone stays.
    function outOfWay(then: var) {
        if (!centre && !centreDrawn) {
            then();
            return;
        }
        // Gone at once: a shot shouldn't wait on an exit animation.
        if (centre || focused)
            apply(P.close(state()), "shot");
        // Every caller waiting runs (a shot and a recording asked for at
        // once must both go ahead).
        afterGone = afterGone.concat([then]);
        if (!goneWait.running)
            goneWait.restart();
    }
    property var afterGone: []
    property Timer goneWait: Timer {
        interval: 40
        repeat: true
        property int settle: 0
        onTriggered: {
            if (root.centreDrawn) {
                settle = 0;
                return;
            }
            // A moment more for the compositor to draw the frame without it.
            settle += interval;
            if (settle < 120)
                return;
            stop();
            settle = 0;
            const waiting = root.afterGone;
            root.afterGone = [];
            for (const f of waiting)
                f();
        }
    }

    function back() {
        apply(P.esc(state()), "esc");
    }

    function hide() {
        apply(P.shiftEsc(state()), "hide");
    }

    function pin() {
        apply(P.pin(state()), "pin");
    }

    function togglePin() {
        apply(P.togglePin(state()), pinned ? "unpin" : "pin");
    }

    // SUPER+Shift+A: pin, or unpin and close.
    function pinKey() {
        apply(P.pinKey(state()), "pinKey");
    }

    function unpin() {
        apply(P.unpin(state()), "unpin");
    }

    // Moving between the home screen and apps inside the phone.
    function goTo(name: string) {
        const next = P.goTo(state(), name);
        app = next.app;
        sub = next.sub;
    }

    // Opens a screen inside the current app (a note, the event form).
    function enter(name: string) {
        sub = name;
    }

    property Timer settle: Timer {
        interval: LauncherPanel.settleMs
        onTriggered: root.waiting = false
    }

    // ── phone.json ──

    property bool loaded: false

    function save() {
        if (!loaded)
            return;
        const text = JSON.stringify({ pinned: pinned, hidden: hidden, monitor: monitor }, null, 4) + "\n";
        if (text !== file.text())
            file.setText(text);
    }

    FileView {
        id: file
        path: Paths.stateDir + "/phone.json"
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        const s = P.parseState(file.text());
        pinned = s.pinned;
        hidden = s.pinned && s.hidden;
        monitor = s.monitor;
        loaded = true;
    }
}

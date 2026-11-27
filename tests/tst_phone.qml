import QtQuick
import QtTest
import "../services/lib/phone.js" as P

TestCase {
    name: "Phone"

    function s(o) {
        return Object.assign({ centre: false, pinned: false, hidden: false, focused: false, app: "home", sub: "" }, o);
    }

    // The time as the bar shows it: 12-hour has its own hours and AM/PM
    // apart (Qt's "h" alone is 24-hour).
    function test_clockFace() {
        compare(P.clockFace(15, 24, false), { time: "3:24", ap: "PM" });
        compare(P.clockFace(0, 5, false), { time: "12:05", ap: "AM" });
        compare(P.clockFace(12, 0, false), { time: "12:00", ap: "PM" });
        compare(P.clockFace(15, 24, true), { time: "15:24", ap: "" });
        compare(P.clockFace(7, 9, true), { time: "07:09", ap: "" });
    }

    function test_appOf() {
        compare(P.appOf("music"), "music");
        compare(P.appOf("kdeconnect"), "kdeconnect");
        compare(P.appOf("nope"), "home");
        compare(P.appOf(""), "home");
    }

    function test_focusKeepsPlace() {
        const s = { centre: false, pinned: true, hidden: false, focused: false, app: "notes", sub: "edit" };
        const f = P.focus(s);
        compare(f.focused, true);
        compare(f.app, "notes");
        compare(f.sub, "edit");
        compare(P.focus(Object.assign({}, s, { hidden: true })).hidden, false);
        compare(P.focus(Object.assign({}, s, { pinned: false })).focused, false);
    }

    function test_pinKey() {
        const docked = { centre: false, pinned: true, hidden: false, focused: true, app: "notes", sub: "edit" };
        const k = P.pinKey(docked);
        compare(k.pinned, false);
        compare(k.centre, false);
        compare(k.focused, false);
        compare(k.app, "home");
        compare(P.pinKey(Object.assign({}, docked, { hidden: true })).pinned, false);
        // Not pinned: the key pins it, as before.
        compare(P.pinKey({ centre: true, pinned: false, hidden: false, focused: false, app: "home", sub: "" }).pinned, true);
        verify(P.handsBack("pinKey"));
        // The button still floats it into the middle.
        compare(P.togglePin(docked).centre, true);
    }

    function test_appForKey() {
        const l = ["music", "clock", "calendar", "weather", "notes", "gallery", "camera", "clipboard", "calculator", "kdeconnect"];
        compare(P.appForKey(l, "1"), "music");
        compare(P.appForKey(l, "9"), "calculator");
        compare(P.appForKey(l, "0"), "kdeconnect");
        compare(P.appForKey(l.slice(0, 9), "0"), "");
        compare(P.appForKey(l, "a"), "");
        compare(P.appForKey(l, ""), "");
    }

    function test_round3Apps() {
        for (const a of ["gallery", "camera", "clipboard", "calculator"])
            compare(P.appOf(a), a);
    }

    function test_pasteHandsBack() {
        verify(P.handsBack("paste"));
        verify(!P.handsBack("close"));
    }

    function test_newApps() {
        for (const a of ["clock", "calendar", "weather", "notes"])
            compare(P.appOf(a), a);
    }

    function test_subBack() {
        const n = s({ centre: true, app: "notes", sub: "edit" });
        const a = P.esc(n);
        compare(a, s({ centre: true, app: "notes" }));
        compare(P.esc(a), s({ centre: true }));
        compare(P.open(n, "clock").sub, "");
        compare(P.close(n).sub, "");
        compare(P.toggle(n).sub, "");
        compare(P.goTo(n, "calendar"), s({ centre: true, app: "calendar" }));
    }

    function test_toggleUnpinned() {
        compare(P.toggle(s({})), s({ centre: true }));
        compare(P.toggle(s({ centre: true, app: "music" })), s({}));
    }

    function test_togglePinned() {
        compare(P.toggle(s({ pinned: true, hidden: true })), s({ pinned: true, focused: true }));
        compare(P.toggle(s({ pinned: true })), s({ pinned: true, focused: true }));
        compare(P.toggle(s({ pinned: true, focused: true })), s({ pinned: true }));
    }

    function test_open() {
        compare(P.open(s({}), "music"), s({ centre: true, app: "music" }));
        compare(P.open(s({ pinned: true, hidden: true }), "kdeconnect"), s({ pinned: true, focused: true, app: "kdeconnect" }));
        compare(P.open(s({}), "nope"), s({ centre: true }));
    }

    function test_esc() {
        compare(P.esc(s({ centre: true, app: "music" })), s({ centre: true }));
        compare(P.esc(s({ centre: true })), s({}));
        compare(P.esc(s({ pinned: true, focused: true })), s({ pinned: true }));
        compare(P.shiftEsc(s({ pinned: true, focused: true })), s({ pinned: true, hidden: true }));
        compare(P.shiftEsc(s({ centre: true })), s({ centre: true }));
    }

    function test_pin() {
        compare(P.pin(s({ centre: true, app: "music" })), s({ pinned: true, focused: true, app: "music" }));
        compare(P.unpin(s({ pinned: true, hidden: true })), s({ centre: true }));
        compare(P.close(s({ pinned: true, focused: true })), s({ pinned: true }));
        compare(P.close(s({ centre: true, app: "music" })), s({}));
    }

    function test_togglePin() {
        compare(P.togglePin(s({ centre: true, app: "music" })), s({ pinned: true, focused: true, app: "music" }));
        compare(P.togglePin(s({})), s({ pinned: true, focused: true }));
        compare(P.togglePin(s({ pinned: true, focused: true })), s({ centre: true }));
        compare(P.togglePin(s({ pinned: true, hidden: true })), s({ centre: true }));
    }

    function test_parseState() {
        compare(P.parseState('{"pinned":true,"hidden":false,"monitor":"DP-1"}'), { pinned: true, hidden: false, monitor: "DP-1" });
        compare(P.parseState('{"pinned":"yes"}'), { pinned: false, hidden: false, monitor: "" });
        compare(P.parseState("junk"), { pinned: false, hidden: false, monitor: "" });
        compare(P.parseState("null"), { pinned: false, hidden: false, monitor: "" });
    }

    function test_handsBack() {
        // Only a key gives the keyboard back to where it came from; a click
        // elsewhere or another panel opening already put it somewhere.
        compare(P.handsBack("toggle"), true);
        compare(P.handsBack("esc"), true);
        compare(P.handsBack("hide"), true);
        compare(P.handsBack("close"), false);
        compare(P.handsBack("unpin"), false);
    }

    // windows: [{ address, workspace }]; shown: the workspaces on screen;
    // order: most recently used first.
    function test_handBack() {
        const wins = [{ address: "0xa", workspace: 1 }, { address: "0xb", workspace: 1 }];
        compare(P.handBack("0xa", wins, [1], ["0xb", "0xa"]), "0xa");
        compare(P.handBack("0xa", [{ address: "0xb", workspace: 1 }], [1], ["0xb"]), "0xb");
        compare(P.handBack("", wins, [1], ["0xb", "0xa"]), "0xb");
    }

    // Switched workspace while the phone had the keyboard: the window it came
    // from is elsewhere now; going back to it would pull you back there.
    function test_handBackStaysOnWorkspace() {
        const wins = [{ address: "0xa", workspace: 1 }, { address: "0xc", workspace: 3 }, { address: "0xd", workspace: 3 }];
        compare(P.handBack("0xa", wins, [3], ["0xa", "0xd", "0xc"]), "0xd");
        // Nothing on the workspace you're on: nobody gets it back.
        compare(P.handBack("0xa", wins, [2], ["0xa", "0xd"]), "");
        // A window there that hasn't been used since the shell started.
        compare(P.handBack("0xa", wins, [3], ["0xa"]), "0xc");
        // Two monitors: a window on either shown workspace is fine.
        compare(P.handBack("0xa", wins, [3, 1], ["0xd", "0xa"]), "0xa");
    }

    function test_dockScreen() {
        compare(P.dockScreen("DP-1", ["eDP-1", "DP-1"], "eDP-1"), "DP-1");
        compare(P.dockScreen("DP-9", ["eDP-1"], "eDP-1"), "eDP-1");
        compare(P.dockScreen("", ["eDP-1"], ""), "eDP-1");
        compare(P.dockScreen("", [], ""), "");
    }

    // After any Vesta panel that took the keyboard lets it go (FocusReturn):
    // start = the workspace when it took it, release = when it let go, now =
    // a moment later (after Hyprland's own refocus).
    function test_afterRelease() {
        // Nothing switched: leave it to Hyprland.
        compare(P.afterRelease(3, 3, 3, "0xa"), { act: "none" });
        // Switched while it held the keyboard: give it to a window here.
        compare(P.afterRelease(3, 4, 4, "0xb"), { act: "focus", window: "0xb" });
        // Switched, and Hyprland pulled you back to the window it had: return.
        compare(P.afterRelease(3, 5, 3, ""), { act: "workspace", workspace: 5 });
        compare(P.afterRelease(3, 5, 3, "0xb"), { act: "workspace", workspace: 5 });
        // Switched to an empty workspace and stayed: nothing to give it to.
        compare(P.afterRelease(3, 5, 5, ""), { act: "none" });
    }

    // Each mode keeps its own phone wallpaper; Normal's is the one set before
    // modes had their own.
    function test_wallpaperPerMode() {
        const map = { spiderman: "/s.png" };
        compare(P.wallpaperFor(map, "/n.png", "spiderman"), "/s.png");
        compare(P.wallpaperFor(map, "/n.png", "normal"), "/n.png");
        compare(P.wallpaperFor({}, "/n.png", "spiderman"), "");
        compare(P.wallpaperFor({ normal: "" }, "/n.png", "normal"), "");
    }

    // Setting one mode's leaves the others alone (and the map unchanged).
    function test_withMode() {
        const map = { normal: "/n.png" };
        const next = P.withMode(map, "spiderman", "/s.png");
        compare(next, { normal: "/n.png", spiderman: "/s.png" });
        compare(map, { normal: "/n.png" });
    }

    // Darkening is on unless a mode turned it off.
    function test_dimPerMode() {
        compare(P.dimFor({}, "spiderman"), true);
        compare(P.dimFor({ spiderman: false }, "spiderman"), false);
        compare(P.dimFor({ spiderman: false }, "normal"), true);
    }

    // Why the centre phone comes or goes: docking moves it, shots hurry it.
    function test_centreReason() {
        compare(P.centreReason("pin"), "dock");
        compare(P.centreReason("unpin"), "dock");
        compare(P.centreReason("pinKey"), "dock");
        compare(P.centreReason("shot"), "shot");
        compare(P.centreReason("close"), "");
        compare(P.centreReason("esc"), "");
    }
}

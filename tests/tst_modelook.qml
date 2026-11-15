import QtQuick
import QtTest
import "../services/lib/modelook.js" as L

TestCase {
    name: "ModeLook"

    readonly property var defs: ({
        normal: { matugen: null, wallpapers: null, cursor: null },
        spiderman: { matugen: "/m.json", wallpapers: { name: "Spider-Man", folder: "~/sp", first: "a.jpg" }, cursor: { theme: "vesta-spider", size: 24 } },
        debug: { matugen: null, wallpapers: null, cursor: null }
    })

    function now(extra) {
        return Object.assign({ wallpaper: "/w/mine.jpg", gtkCursor: "catppuccin", home: "/h",
                               userCursor: { theme: "catppuccin-mocha-mauve-cursors", size: 24 } }, extra || {});
    }

    function fresh() {
        return L.parseState("");
    }

    function test_parseStateJunk() {
        const d = { applied: "normal", normalWallpaper: "", lastWallpaper: {}, gtkCursorBefore: "" };
        compare(L.parseState("{oops"), d);
        compare(L.parseState('{"applied":5,"lastWallpaper":[]}'), d);
        compare(L.parseState('{"applied":"spiderman","lastWallpaper":{"spiderman":"/x.png","bad":3}}').lastWallpaper, { spiderman: "/x.png" });
        compare(L.parseState("null"), d);
    }

    function test_enterFromNormal() {
        const r = L.transition(fresh(), "normal", "spiderman", defs, now());
        compare(r.actions, [["matugenJson", "/m.json"], ["wallpaper", "/h/sp/a.jpg", "/h/sp"], ["hyprCursor", "vesta-spider", 24], ["gtkCursor", "vesta-spider"]]);
        compare(r.state.normalWallpaper, "/w/mine.jpg");
        compare(r.state.gtkCursorBefore, "catppuccin");
        compare(r.state.applied, "spiderman");
    }

    function test_enterPicksDefaultThenLast() {
        const st = fresh();
        st.lastWallpaper.spiderman = "/x.png";
        const r = L.transition(st, "normal", "spiderman", defs, now());
        compare(r.actions[1], ["wallpaper", "/x.png", "/h/sp"]);
    }

    function test_leaveToNormal() {
        const mid = L.transition(fresh(), "normal", "spiderman", defs, now()).state;
        const r = L.transition(mid, "spiderman", "normal", defs, now({ wallpaper: "/h/sp/a.jpg", gtkCursor: "vesta-spider" }));
        compare(r.actions, [["matugenImage"], ["wallpaper", "/w/mine.jpg"], ["hyprCursor", "catppuccin-mocha-mauve-cursors", 24], ["gtkCursor", "catppuccin"]]);
        compare(r.state.gtkCursorBefore, "");
        compare(r.state.applied, "normal");
    }

    // Never set a wallpaper through Vesta: nothing to restore, but the
    // mode's colours mustn't stay on the apps.
    function test_leaveWithoutNormalWallpaper() {
        const mid = L.transition(fresh(), "normal", "spiderman", defs, now({ wallpaper: "" })).state;
        compare(mid.normalWallpaper, "");
        const r = L.transition(mid, "spiderman", "normal", defs, now());
        compare(r.actions[0], ["matugenImage"]);
        verify(!r.actions.some(a => a[0] === "wallpaper"));
    }

    function test_modeToModeKeepsNormal() {
        let st = L.transition(fresh(), "normal", "spiderman", defs, now()).state;
        const hop = L.transition(st, "spiderman", "debug", defs, now({ wallpaper: "/h/sp/a.jpg", gtkCursor: "vesta-spider" }));
        st = hop.state;
        compare(st.normalWallpaper, "/w/mine.jpg");
        compare(st.gtkCursorBefore, "catppuccin");
        // debug has no cursor: the user's comes back while it's on.
        compare(hop.actions, [["hyprCursor", "catppuccin-mocha-mauve-cursors", 24], ["gtkCursor", "catppuccin"]]);
        const r = L.transition(st, "debug", "normal", defs, now({ wallpaper: "/h/sp/a.jpg", gtkCursor: "catppuccin" }));
        compare(r.actions, [["matugenImage"], ["wallpaper", "/w/mine.jpg"], ["hyprCursor", "catppuccin-mocha-mauve-cursors", 24], ["gtkCursor", "catppuccin"]]);
        compare(r.state.gtkCursorBefore, "");
    }

    function test_sameModeNoActions() {
        const st = L.transition(fresh(), "normal", "spiderman", defs, now()).state;
        compare(L.transition(st, "spiderman", "spiderman", defs, now()).actions, []);
    }

    function test_recordWallpaper() {
        let st = L.recordWallpaper(fresh(), "normal", "/w/new.jpg");
        compare(st.normalWallpaper, "/w/new.jpg");
        st = L.recordWallpaper(st, "spiderman", "/h/sp/b.jpg");
        compare(st.lastWallpaper.spiderman, "/h/sp/b.jpg");
        compare(st.normalWallpaper, "/w/new.jpg");
    }

    function test_reapplyCursorOnly() {
        compare(L.reapply(defs, "spiderman", now()), [["hyprCursor", "vesta-spider", 24], ["gtkCursor", "vesta-spider"]]);
        compare(L.reapply(defs, "normal", now()), [["hyprCursor", "catppuccin-mocha-mauve-cursors", 24]]);
    }

    function test_gsettingsString() {
        compare(L.gsettingsString("'Adwaita'\n"), "Adwaita");
        compare(L.gsettingsString(""), "");
    }

    // A mode cursor without its own size uses the user's, so it doesn't
    // suddenly shrink or grow.
    function test_cursorSizeFollowsUser() {
        const d = Object.assign({}, defs, { spiderman: Object.assign({}, defs.spiderman, { cursor: { theme: "vesta-spider" } }) });
        const r = L.transition(fresh(), "normal", "spiderman", d, now({ userCursor: { theme: "catppuccin", size: 40 } }));
        compare(r.actions[2], ["hyprCursor", "vesta-spider", 40]);
        compare(L.reapply(d, "spiderman", now({ userCursor: { theme: "catppuccin", size: 40 } }))[0], ["hyprCursor", "vesta-spider", 40]);
    }

    // Wallpaper.current can name the cache link itself; restoring "the link"
    // would re-show the mode's wallpaper and loop the link.
    function test_neverSavesCacheLink() {
        const r = L.transition(fresh(), "normal", "spiderman", defs, now({ wallpaper: "/h/.cache/current_wallpaper_source" }));
        compare(r.state.normalWallpaper, "");
    }

    // State file lost mid-mode: startup sees normal -> spiderman, but what's
    // on the desktop is the mode's, not the user's, so nothing is saved.
    function test_neverSavesModeLook() {
        const r = L.transition(fresh(), "normal", "spiderman", defs, now({ wallpaper: "/h/sp/b.jpg", gtkCursor: "vesta-spider" }));
        compare(r.state.normalWallpaper, "");
        compare(r.state.gtkCursorBefore, "");
    }

    // The mode's wallpaper was deleted: another from its folder, at random.
    function test_fallbackWallpaper() {
        const found = ["/h/sp/a.jpg", "/h/sp/notes.txt", "/h/sp/b.png", ""];
        compare(L.fallbackWallpaper(found, 0), "/h/sp/a.jpg");
        compare(L.fallbackWallpaper(found, 0.99), "/h/sp/b.png");
        compare(L.fallbackWallpaper(["/h/sp/readme"], 0.5), "");
        compare(L.fallbackWallpaper([], 0.5), "");
    }

    // ── a cursor theme chosen per mode (Settings → Look) ──

    function test_withChosen() {
        const d = L.withChosen(defs, { spiderman: "miku", normal: "", debug: 5 });
        compare(d.spiderman.cursor, { theme: "miku" });
        compare(d.normal.cursor, null);
        compare(d.debug.cursor, null);
        // The mode's other keys stay, and the original isn't touched.
        compare(d.spiderman.matugen, "/m.json");
        compare(defs.spiderman.cursor.theme, "vesta-spider");
        compare(L.withChosen(defs, null), defs);
    }

    function test_chosenCursorOnEnter() {
        const d = L.withChosen(defs, { spiderman: "miku" });
        const r = L.transition(fresh(), "normal", "spiderman", d, now());
        compare(r.actions.slice(2), [["hyprCursor", "miku", 24], ["gtkCursor", "miku"]]);
    }

    // Normal with a chosen theme: it goes on when coming back, and the
    // user's own GTK theme stays saved for when the choice is cleared.
    function test_chosenCursorInNormal() {
        const d = L.withChosen(defs, { normal: "rimuru" });
        const mid = L.transition(fresh(), "normal", "spiderman", d, now({ gtkCursor: "rimuru" })).state;
        const r = L.transition(Object.assign(mid, { gtkCursorBefore: "catppuccin" }), "spiderman", "normal", d, now({ gtkCursor: "vesta-spider" }));
        compare(r.actions.slice(-2), [["hyprCursor", "rimuru", 24], ["gtkCursor", "rimuru"]]);
        compare(r.state.gtkCursorBefore, "catppuccin");
        compare(L.reapply(d, "normal", now()), [["hyprCursor", "rimuru", 24], ["gtkCursor", "rimuru"]]);
        // Leaving again: GTK shows the chosen theme, not the user's; the
        // saved one is kept.
        const out = L.transition(r.state, "normal", "spiderman", d, now({ gtkCursor: "rimuru" }));
        compare(out.state.gtkCursorBefore, "catppuccin");
    }

    // The choice changed while the mode is on: it applies at once.
    function test_chooseInMode() {
        const d = L.withChosen(defs, { spiderman: "miku" });
        const r = L.choose(fresh(), "spiderman", d, now());
        compare(r.actions, [["hyprCursor", "miku", 24], ["gtkCursor", "miku"]]);
        compare(r.state, fresh());
        // Cleared: the mode's own again.
        compare(L.choose(fresh(), "spiderman", defs, now({ gtkCursor: "miku" })).actions, [["hyprCursor", "vesta-spider", 24], ["gtkCursor", "vesta-spider"]]);
    }

    function test_chooseInNormal() {
        const d = L.withChosen(defs, { normal: "rimuru" });
        const r = L.choose(fresh(), "normal", d, now());
        compare(r.actions, [["hyprCursor", "rimuru", 24], ["gtkCursor", "rimuru"]]);
        compare(r.state.gtkCursorBefore, "catppuccin");
        // Another pick: the first saved value is still the user's.
        const d2 = L.withChosen(defs, { normal: "miku" });
        const r2 = L.choose(r.state, "normal", d2, now({ gtkCursor: "rimuru" }));
        compare(r2.state.gtkCursorBefore, "catppuccin");
        // Cleared: the user's own, for Hyprland and GTK.
        const r3 = L.choose(r2.state, "normal", defs, now({ gtkCursor: "miku" }));
        compare(r3.actions, [["hyprCursor", "catppuccin-mocha-mauve-cursors", 24], ["gtkCursor", "catppuccin"]]);
        compare(r3.state.gtkCursorBefore, "");
    }

    // `find` prints each theme folder's cursors/ or manifest.hl.
    function test_cursorThemes() {
        const text = "/usr/share/icons/Adwaita/cursors\n/h/.local/share/icons/vesta-spider/manifest.hl\n/h/.local/share/icons/vesta-spider/cursors\n/h/.icons/Miku Set/cursors\n\n";
        compare(L.cursorThemes(text), ["Adwaita", "Miku Set", "vesta-spider"]);
        compare(L.cursorThemes(""), []);
    }
}

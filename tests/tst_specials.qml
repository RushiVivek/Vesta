import QtQuick
import QtTest
import "../services/lib/specials.js" as S

TestCase {
    name: "Specials"

    readonly property var fooyin: ({ name: "music", command: "fooyin", class: "fooyin" })
    readonly property var koto: ({ name: "koto", command: "koto serve", class: "koto" })

    function w(address, appClass, workspace, workspaceName) {
        return { address: address, appClass: appClass, workspace: workspace, workspaceName: workspaceName };
    }

    function test_validateOk() {
        compare(S.validateApp(fooyin, [koto]), "");
    }

    function test_validateName() {
        compare(S.validateApp({ name: "my app", command: "x", class: "x" }, []), "Name can only use letters, digits, - and _");
        compare(S.validateApp({ name: "", command: "x", class: "x" }, []), "Name can only use letters, digits, - and _");
        compare(S.validateApp({ name: "koto", command: "x", class: "y" }, [koto]), "Name already used");
        compare(S.validateApp({ name: "scratchpad", command: "x", class: "y" }, []), "Name is reserved");
    }

    function test_validateFields() {
        compare(S.validateApp({ name: "a", command: " ", class: "x" }, []), "");
        compare(S.validateApp({ name: "a", command: "x", class: "" }, []), "Window class is empty");
    }

    function test_normalizeDropsBad() {
        compare(S.normalizeApps("x"), []);
        const out = S.normalizeApps([fooyin, { name: "music", command: "y", class: "y" }, { name: "bad name", command: "z", class: "z" }, { name: " koto ", command: "koto serve", class: 5 }]);
        compare(out.map(a => a.name), ["music", "koto"]);
        compare(out[1].class, "5");
    }

    // Settings hands a saved list over as an array-like object, not an Array.
    function test_normalizeArrayLike() {
        compare(S.normalizeApps({ length: 1, 0: fooyin }).map(a => a.name), ["music"]);
    }

    // Settings drafts: a valid draft is saved; an invalid one keeps its saved
    // version (`orig`), or is left out when it has none.
    function test_draftErrors() {
        const d = [{ name: "music", command: "fooyin", class: "fooyin", orig: null }, { name: "music", command: "x", class: "x", orig: null }, { name: "", command: "", class: "", orig: null }];
        compare(S.draftErrors(d), ["Name already used", "Name already used", "Name can only use letters, digits, - and _"]);
    }

    // Renaming an app to another's name must not drop the other one.
    function test_renameOntoSavedNameKeepsBoth() {
        const a = { name: "a", command: "x", class: "ca" };
        const b = { name: "b", command: "y", class: "cb" };
        const d = [{ name: "b", command: "x", class: "ca", orig: a }, { name: "b", command: "y", class: "cb", orig: b }];
        compare(S.savedFromDrafts(d), [a, b]);
        compare(S.draftErrors(d)[0], "Name already used");
    }

    function test_validateDuplicateClass() {
        compare(S.validateApp({ name: "n", command: "x", class: "FOOYIN" }, [fooyin]), "Window class already used");
        compare(S.normalizeApps([fooyin, { name: "n", command: "x", class: "fooyin" }]).map(a => a.name), ["music"]);
    }

    function test_savedFromDrafts() {
        const d = [{ name: "my app", command: "koto serve", class: "koto", orig: koto }, { name: " music ", command: "fooyin", class: "fooyin", orig: null }, { name: "", command: "", class: "", orig: null }];
        compare(S.savedFromDrafts(d), [koto, fooyin]);
    }

    function test_specialOf() {
        compare(S.specialOf("special:music"), "music");
        compare(S.specialOf("3"), "");
    }

    function test_straysCaseInsensitive() {
        compare(S.strays([w("0x1", "Fooyin", 3, "3")], [fooyin]), [{ address: "0x1", name: "music" }]);
    }

    function test_straysSkipHome() {
        compare(S.strays([w("0x1", "fooyin", -98, "special:music")], [fooyin]), []);
    }

    function test_straysSkipMinimized() {
        compare(S.strays([w("0x1", "fooyin", -97, "special:minimized")], [fooyin]), []);
    }

    function test_straysFromOtherSpecial() {
        // Only regular workspaces count as out of place (the spec): one the user
        // put in the scratchpad or a special workspace of their own stays.
        compare(S.strays([w("0x1", "fooyin", -96, "special:scratchpad")], [fooyin]), []);
    }

    function test_hideActionNone() {
        compare(S.hideAction(null, 3, "minimized"), null);
        compare(S.hideAction({ address: "" }, 3, "scratchpad"), null);
    }

    // SUPER+H (minimized) and SUPER+Shift+S (scratchpad): send the window
    // there, or back to the regular workspace from it.
    function test_hideAction() {
        compare(S.hideAction(w("0x1", "kitty", 3, "3"), 3, "minimized"), { kind: "send" });
        compare(S.hideAction(w("0x1", "kitty", -96, "special:scratchpad"), 3, "minimized"), { kind: "send" });
        compare(S.hideAction(w("0x1", "kitty", -97, "special:minimized"), 4, "minimized"), { kind: "restore", workspace: 4 });
    }

    function test_hideActionScratchpad() {
        compare(S.hideAction(w("0x1", "kitty", 3, "3"), 3, "scratchpad"), { kind: "send" });
        compare(S.hideAction(w("0x1", "kitty", -96, "special:scratchpad"), 5, "scratchpad"), { kind: "restore", workspace: 5 });
        compare(S.hideAction(w("0x1", "kitty", -97, "special:minimized"), 5, "scratchpad"), { kind: "send" });
    }

    function test_pickPlanStart() {
        compare(S.pickPlan(fooyin, [], ""), { start: true, fetch: "", toggle: true });
    }

    function test_pickPlanFetchMinimized() {
        compare(S.pickPlan(fooyin, [w("0x1", "fooyin", -97, "special:minimized")], ""), { start: false, fetch: "0x1", toggle: true });
    }

    function test_pickPlanShowHide() {
        const ws = [w("0x1", "fooyin", -98, "special:music")];
        compare(S.pickPlan(fooyin, ws, ""), { start: false, fetch: "", toggle: true });
        compare(S.pickPlan(fooyin, ws, "music"), { start: false, fetch: "", toggle: true });
        compare(S.pickPlan(fooyin, [w("0x1", "fooyin", -97, "special:minimized")], "music"), { start: false, fetch: "0x1", toggle: false });
    }

    // SUPER+B: closes the open menu; hides a background app's workspace
    // showing here; otherwise opens the menu.
    function test_menuKeyAction() {
        compare(S.menuKeyAction(true, "music", [fooyin]), "close");
        compare(S.menuKeyAction(false, "music", [fooyin]), "hide");
        compare(S.menuKeyAction(false, "scratchpad", [fooyin]), "open");
        compare(S.menuKeyAction(false, "", [fooyin]), "open");
    }

    function test_layoutIndex() {
        compare(S.layoutIndex("dwindle", 1), 1);
        compare(S.layoutIndex("monocle", 1), 0);
        compare(S.layoutIndex("dwindle", -1), 3);
        compare(S.layoutIndex("weird", 1), 1);
    }

    function test_layoutRuleTarget() {
        compare(S.layoutRuleTarget("special:scratchpad", -97), "special:scratchpad");
        // Hyprland 0.57: a runtime rule for "name:3" changes nothing; "3" does.
        compare(S.layoutRuleTarget("3", 3), "3");
        compare(S.layoutRuleTarget("work", 5), "5");
    }

    function test_layoutRuleLua() {
        compare(S.layoutRuleLua("3", "master"), 'hl.workspace_rule({ workspace = "3", layout = "master" })');
        compare(S.layoutRuleLua("special:scratchpad", "monocle"), 'hl.workspace_rule({ workspace = "special:scratchpad", layout = "monocle" })');
    }

    function test_pickLayoutKeepsFirstBase() {
        let p = S.pickLayout({}, "3", "master", "dwindle");
        compare(p["3"], { layout: "master", base: "dwindle", used: false });
        // A second pick keeps the config's layout as the base, not the first pick.
        p = S.pickLayout(p, "3", "monocle", "master");
        compare(p["3"].base, "dwindle");
        compare(p["3"].layout, "monocle");
        // Picking the config's layout again forgets the pick.
        compare(Object.keys(S.pickLayout(p, "3", "dwindle", "monocle")), []);
    }

    function test_settleMarksUsed() {
        const r = S.settlePicks({ "3": { layout: "master", base: "dwindle", used: false } }, [w("0x1", "kitty", 3, "3")]);
        compare(r.picks["3"].used, true);
        compare(r.reset, []);
        verify(r.changed);
    }

    function test_settleKeepsUnusedEmpty() {
        // Picked on an empty workspace: it waits for its first window.
        const picks = { "4": { layout: "master", base: "dwindle", used: false } };
        const r = S.settlePicks(picks, []);
        compare(r.picks, picks);
        compare(r.reset, []);
        verify(!r.changed);
    }

    function test_settleResetsEmptied() {
        const picks = {
            "3": { layout: "master", base: "dwindle", used: true },
            "special:scratchpad": { layout: "monocle", base: "dwindle", used: true }
        };
        const r = S.settlePicks(picks, [w("0x1", "kitty", -98, "special:scratchpad")]);
        compare(r.reset, [{ target: "3", layout: "dwindle" }]);
        compare(Object.keys(r.picks), ["special:scratchpad"]);
        verify(r.changed);
    }

    function test_normalizePicks() {
        const raw = {
            "3": { layout: "master", base: "dwindle", used: true },
            "special:music": { layout: "scrolling", base: "dwindle", used: false },
            "x\"y": { layout: "master", base: "dwindle" },
            "5": { layout: "weird", base: "dwindle" },
            "6": { layout: "master", base: "weird" }
        };
        compare(S.normalizePicks(raw), {
            "3": { layout: "master", base: "dwindle", used: true },
            "special:music": { layout: "scrolling", base: "dwindle", used: false }
        });
        compare(S.normalizePicks(null), {});
        compare(S.normalizePicks("nope"), {});
    }
}

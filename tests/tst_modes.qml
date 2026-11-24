import QtQuick
import QtTest
import "../core/lib/modes.js" as M

TestCase {
    name: "Modes"

    function test_lockCommandsNone() {
        compare(M.lockCommands({ lockTheme: "" }), []);
        compare(M.lockCommands(undefined), []);
        compare(M.lockCommands({ lockTheme: "", lockSettings: { "a.b": "c" } }), []);
    }

    function test_lockCommandsThemeThenSettings() {
        compare(M.lockCommands({ lockTheme: "spider-man", lockSettings: { "spider-man.suit": "black-suit" } }),
                [["darwan", "set", "lock.theme", "spider-man"], ["darwan", "set", "spider-man.suit", "black-suit"]]);
        compare(M.lockCommands({ lockTheme: "rei", lockSettings: { "z.k": "1", "a.k": "2" } }),
                [["darwan", "set", "lock.theme", "rei"], ["darwan", "set", "a.k", "2"], ["darwan", "set", "z.k", "1"]]);
        compare(M.lockCommands({ lockTheme: "rei" }), [["darwan", "set", "lock.theme", "rei"]]);
    }

    function test_resolveFromCurrent() {
        const defs = { normal: { colors: null }, debug: { colors: { a: 1 } } };
        compare(M.resolve(defs, "debug", "colors"), { a: 1 });
    }

    function test_resolveFallsBackForMissingKind() {
        const defs = { normal: { choreographies: { panel: "N" } }, debug: { choreographies: {} } };
        compare(M.resolve(defs, "debug", "choreographies", "panel"), "N");
    }

    function test_unknownModeFallsBackToNormal() {
        compare(M.effectiveMode(["normal"], "spiderman"), "normal");
    }

    function test_hyprActionsSwitchToLua() {
        compare(M.hyprActions("", "X", "switch"), [["eval", "X"]]);
    }

    function test_hyprActionsBackToNormalReloads() {
        compare(M.hyprActions("X", "", "switch"), [["reload"]]);
    }

    function test_hyprActionsReloadNoLoop() {
        compare(M.hyprActions("", "", "configreloaded"), []);
        compare(M.hyprActions("X", "X", "configreloaded"), [["eval", "X"]]);
    }

    // A setting re-applied that comes out the same (the frame already
    // picked, picked again) leaves Hyprland alone: a reload would flicker.
    function test_hyprActionsSameLuaDoesNothing() {
        compare(M.hyprActions("X", "X", "switch"), []);
    }

    // Leftovers from the previous mode must not survive: reload resets to the
    // user's files, and the configreloaded event then applies the new mode.
    function test_hyprActionsBetweenThemedModesReloads() {
        compare(M.hyprActions("X", "Y", "switch"), [["reload"]]);
    }

    // At startup prevLua is what the shell last applied before it stopped
    // (crash, restart, settings edited while off). Hyprland may still hold it.
    function test_hyprActionsStartupClearsStaleLua() {
        compare(M.hyprActions("X", "", "startup"), [["reload"]]);
        compare(M.hyprActions("X", "Y", "startup"), [["reload"]]);
    }

    function test_hyprActionsStartupAppliesCurrent() {
        compare(M.hyprActions("", "Y", "startup"), [["eval", "Y"]]);
        compare(M.hyprActions("Y", "Y", "startup"), [["eval", "Y"]]);
        compare(M.hyprActions("", "", "startup"), []);
    }

    // A mode that sets none of the outside-look keys gets Normal's nulls.
    function test_resolveNewKeys() {
        const defs = { normal: { matugen: null, wallpapers: null, cursor: null }, debug: { matugen: undefined } };
        for (const key of ["matugen", "wallpapers", "cursor"])
            compare(M.resolve(defs, "debug", key) ?? null, null, key);
        const sp = { normal: defs.normal, spiderman: { matugen: "/m.json" } };
        compare(M.resolve(sp, "spiderman", "matugen"), "/m.json");
    }

    // The power view: unset means the ring, and a mode only gets its own.
    function test_resolvePowerView() {
        const defs = { normal: {}, spiderman: { powerView: "shatter" }, debug: {} };
        compare(M.resolve(defs, "normal", "powerView"), undefined);
        compare(M.resolve(defs, "spiderman", "powerView"), "shatter");
        compare(M.resolve(defs, "debug", "powerView"), undefined);
    }

    // The focus view's layout: unset means the strip, and a mode only gets
    // its own.
    function test_resolveOverviewView() {
        const defs = { normal: {}, spiderman: { overviewView: "skyline" }, debug: {} };
        compare(M.resolve(defs, "normal", "overviewView"), undefined);
        compare(M.resolve(defs, "spiderman", "overviewView"), "skyline");
        compare(M.resolve(defs, "debug", "overviewView"), undefined);
    }

    // Normal's pack, built from its source (`qs.core` only resolves inside
    // Quickshell).
    function normal() {
        const url = Qt.resolvedUrl("../modes/normal/ModePack.qml");
        const xhr = new XMLHttpRequest();
        xhr.open("GET", url, false);
        xhr.send();
        const src = xhr.responseText.replace("import qs.core", 'import "' + Qt.resolvedUrl("../core") + '"');
        return Qt.createQmlObject(src, this, url);
    }

    // Settings, Alt+Tab and the wallpaper picker got kinds of their own, so a
    // mode can treat them apart from small panels; Normal keeps their look.
    function test_normalDefinesNewKinds() {
        const p = normal();
        for (const k of ["window", "switcher", "picker"])
            verify(p.choreographies[k] instanceof Component, k);
        p.destroy();
    }

    function test_normalTokens() {
        const p = normal();
        compare(p.style.fillScreen, false);
        compare(p.style.hangGap, 0);
        compare(p.lingerMs, 300);
        p.destroy();
    }
}

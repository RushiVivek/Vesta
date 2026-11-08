import QtQuick
import QtTest
import "../core/lib/modes.js" as M

TestCase {
    name: "Modes"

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
}

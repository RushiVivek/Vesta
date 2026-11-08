import QtQuick
import QtTest
import "../core/lib/palette.js" as P

TestCase {
    name: "Palette"

    readonly property var mocha: ({
        base: "#1e1e2e", surface: "#313244", overlay: "#45475a",
        text: "#cdd6f4", subtext: "#a6adc8",
        accent: "#cba6f7", onAccent: "#11111b", urgent: "#f38ba8"
    })

    readonly property var families: [
        "catppuccin", "gruvbox", "monokai", "nord",
        "dracula", "tokyo-night", "rose-pine", "everforest"
    ]

    function without(obj, key) {
        const copy = Object.assign({}, obj);
        delete copy[key];
        return copy;
    }

    function readJson(url) {
        const xhr = new XMLHttpRequest();
        xhr.open("GET", url, false);
        xhr.send();
        return JSON.parse(xhr.responseText);
    }

    function test_validAccepted() {
        compare(P.validate(mocha).accent, "#cba6f7");
    }

    function test_missingRoleRejected() {
        compare(P.validate(without(mocha, "urgent")), null);
    }

    function test_garbageRejected() {
        compare(P.validate(null), null);
        compare(P.validate("x"), null);
        compare(P.validate(Object.assign({}, mocha, { accent: "purple" })), null);
    }

    // Every family has both looks, so switching scheme always works.
    function test_presetsValid() {
        for (const family of families) {
            for (const scheme of ["dark", "light"]) {
                const json = readJson(Qt.resolvedUrl("../palettes/" + family + "-" + scheme + ".json"));
                verify(P.validate(json) !== null, family + "-" + scheme + " is not a valid palette");
            }
        }
    }

    function test_sourcePicksScheme() {
        compare(P.source("gruvbox", "dark"), "palettes/gruvbox-dark.json");
        compare(P.source("gruvbox", "light"), "palettes/gruvbox-light.json");
        compare(P.source("wallpaper", "light"), "wallpaper/palette-light.json");
    }

    function test_unknownSchemeIsDark() {
        compare(P.source("nord", "purple"), "palettes/nord-dark.json");
    }

    function test_fallbackFollowsScheme() {
        compare(P.fallbackSource("light"), "palettes/catppuccin-light.json");
        compare(P.fallbackSource("dark"), "palettes/catppuccin-dark.json");
    }

    // The wallpaper tool rewrites its file in place; a read that lands
    // mid-write must keep the current colours, not flash to the fallback.
    function test_badReadKeepsCurrentFromSameSource() {
        compare(P.next({ a: 1 }, "s", null, "s", { f: 1 }), { a: 1 });
    }

    function test_badReadOfNewSourceUsesFallback() {
        compare(P.next({ a: 1 }, "s", null, "t", { f: 1 }), { f: 1 });
    }

    function test_goodReadWins() {
        compare(P.next({ a: 1 }, "s", { b: 2 }, "s", { f: 1 }), { b: 2 });
    }

    function test_nothingYetUsesFallback() {
        compare(P.next(null, "", null, "s", { f: 1 }), { f: 1 });
    }

    // Optional roles fill from a required one, so Normal palettes need no edits.
    function test_completeFillsOptional() {
        const c = P.complete(mocha);
        compare(c.ink, "#1e1e2e");
        compare(c.highlight, "#cba6f7");
        compare(mocha.ink, undefined);
    }

    function test_completeKeepsOwn() {
        const c = P.complete(Object.assign({}, mocha, { ink: "#0b0b0f", highlight: "#ffd23f" }));
        compare(c.ink, "#0b0b0f");
        compare(c.highlight, "#ffd23f");
    }

    function test_completeBadOptional() {
        compare(P.complete(Object.assign({}, mocha, { ink: "red" })).ink, "#1e1e2e");
    }

    function test_completeInvalid() {
        compare(P.complete(without(mocha, "accent")), null);
    }
}

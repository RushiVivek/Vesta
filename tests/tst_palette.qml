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

    readonly property var presets: [
        "catppuccin-mocha", "catppuccin-macchiato", "catppuccin-frappe", "catppuccin-latte",
        "gruvbox-dark", "gruvbox-light", "monokai", "nord",
        "dracula", "tokyo-night", "rose-pine", "everforest-dark"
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

    function test_presetsValid() {
        for (const name of presets) {
            const json = readJson(Qt.resolvedUrl("../palettes/" + name + ".json"));
            verify(P.validate(json) !== null, name + " is not a valid palette");
        }
    }
}

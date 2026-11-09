import QtQuick
import QtTest
import "../core/lib/sprites.js" as Sp

// The sprite engine's rules (core/lib/sprites.js).
TestCase {
    name: "Sprites"

    readonly property var index: ({ packs: [
        { id: "cosmic", skins: [{ id: "default" }, { id: "red" }] },
        { id: "luka", skins: [{ id: "default" }] }
    ] })

    // A missing or misspelt choice falls back to the first pack / skin.
    function test_pickFigure() {
        compare(Sp.pickFigure(index, "luka", "x"), { pack: "luka", skin: "default" });
        compare(Sp.pickFigure(index, "gone", "red"), { pack: "cosmic", skin: "red" });
        compare(Sp.pickFigure(index, "", ""), { pack: "cosmic", skin: "default" });
        compare(Sp.pickFigure(null, "cosmic", "red"), null);
        compare(Sp.pickFigure({ packs: [] }, "cosmic", "red"), null);
        compare(Sp.pickFigure({ packs: [{ id: "x", skins: [] }] }, "x", ""), null);
    }
}

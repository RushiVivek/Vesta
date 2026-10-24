import QtQuick
import QtTest
import "../services/lib/lists.js" as L

TestCase {
    name: "Lists"

    function test_xkbLayouts() {
        const text = "! model\n  pc104  Generic 104-key PC\n! layout\n  us  English (US)\n  de  German\n\n! variant\n  nodeadkeys  de: German (no dead keys)\n";
        compare(L.xkbLayouts(text), [{ id: "us", name: "English (US)" }, { id: "de", name: "German" }]);
    }
    function test_darwanThemes() {
        const text = "Clockwork · 3\n     clockwork/neo-orbital  Neo-Orbital         light · dark\n     clockwork/orbital      Orbital             light · dark\n\nPixel · 11\n     pixel-coffee           Coffee\n     pixel-dusk-city        Dusk City\n";
        const r = L.darwanThemes(text);
        compare(r.length, 4);
        compare(r[0], { id: "clockwork/neo-orbital", name: "Neo-Orbital" });
        compare(r[2], { id: "pixel-coffee", name: "Coffee" });
        compare(r[3].name, "Dusk City");
    }
}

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
    // `darwan list` marks the lock theme L and the SDDM theme S, before the id.
    function test_darwanThemesMarked() {
        const text = "Other · 3\n  L  nier-automata          NieR: Automata      light · dark\n   S rei                    Rei\n  LS forest                 Forest\n     osu                    osu!                1 font missing\n";
        const r = L.darwanThemes(text);
        compare(r.length, 4);
        compare(r[0], { id: "nier-automata", name: "NieR: Automata" });
        compare(r[1], { id: "rei", name: "Rei" });
        compare(r[2], { id: "forest", name: "Forest" });
        compare(r[3], { id: "osu", name: "osu!" });
    }
}

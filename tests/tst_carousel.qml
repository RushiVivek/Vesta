import QtQuick
import QtTest
import "../services/lib/carousel.js" as C

TestCase {
    name: "Carousel"

    function test_flatMiddle() {
        const p = C.place("flat", 0, 600);
        compare(p.scale, 1);
        compare(p.opacity, 1);
        compare(p.x, 0);
        compare(p.y, 0);
        verify(C.visible("flat", 0));
    }
    // Neighbours mirror each other, smaller and fainter, and sit under the middle.
    function test_flatSides() {
        const l = C.place("flat", -1, 600);
        const r = C.place("flat", 1, 600);
        compare(l.x, -r.x);
        verify(r.x > 0);
        compare(r.scale, 0.62);
        compare(l.scale, 0.62);
        fuzzyCompare(r.opacity, 0.78, 1e-9);
        compare(C.place("flat", 2, 600).scale, 0.42);
        fuzzyCompare(C.place("flat", -2, 600).opacity, 0.56, 1e-9);
        verify(r.z < C.place("flat", 0, 600).z);
        verify(C.place("flat", 2, 600).x > r.x);
    }
    // Further than two away: not shown, and waiting just past the last one
    // shown, so a card coming in slides in from the side.
    function test_flatHidden() {
        verify(!C.visible("flat", 3));
        verify(!C.visible("flat", -40));
        verify(C.visible("flat", -2));
        const far = C.place("flat", 40, 600);
        compare(far.opacity, 0);
        compare(far.x, C.place("flat", 3, 600).x);
        verify(far.x > C.place("flat", 2, 600).x);
        compare(C.place("flat", -40, 600).x, -far.x);
    }
    // Spacing grows with the card width.
    function test_flatScalesWithWidth() {
        compare(C.place("flat", 1, 1200).x, 2 * C.place("flat", 1, 600).x);
    }
    // How far from the middle a style shows cards: the carousel builds cards
    // that far out, plus one waiting just past the edge.
    function test_reach() {
        compare(C.reach("flat"), 2);
        compare(C.reach("nope"), 2);
        for (let d = 0; d <= C.reach("flat"); d++)
            verify(C.visible("flat", d));
        verify(!C.visible("flat", C.reach("flat") + 1));
    }
    function test_unknownStyleIsFlat() {
        for (const d of [-3, -1, 0, 1, 2, 5])
            compare(C.place("nope", d, 600), C.place("flat", d, 600));
        compare(C.visible("nope", 2), true);
        compare(C.visible("nope", 3), false);
    }
}

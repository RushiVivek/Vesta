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
    // Cover flow: the two sides mirror each other, turned away; the middle faces you.
    function test_coverSymmetric() {
        for (const d of [1, 2, 3]) {
            const l = C.place("cover", -d, 600);
            const r = C.place("cover", d, 600);
            compare(l.x, -r.x);
            compare(l.rotY, -r.rotY);
            compare(l.opacity, r.opacity);
            verify(r.rotY !== 0);
        }
        const m = C.place("cover", 0, 600);
        compare(m.x, 0);
        compare(m.rotY, 0);
        compare(m.opacity, 1);
        compare(C.place("cover", 1, 300).x, 205);
        compare(C.place("cover", 1, 600).x, 410);
        compare(C.place("cover", 40, 600).opacity, 0);
    }
    // Arc: the further out, the lower and the more tilted.
    function test_arcCurve() {
        let last = -1;
        for (const d of [0, 1, 2]) {
            const y = C.place("arc", d, 600).y;
            verify(y > last);
            last = y;
            compare(C.place("arc", -d, 600).y, y);
        }
        compare(C.place("arc", 0, 600).y, 0);
        compare(C.place("arc", 1, 300).y, 18);
        compare(C.place("arc", 2, 300).scale, 0.5);
        compare(C.place("arc", -1, 300).rot, -16);
        compare(C.place("arc", 40, 600).opacity, 0);
    }
    // Deck: each card further out sits lower in the stack and is dimmed.
    function test_deckStacks() {
        let last = Infinity;
        for (const d of [0, 1, 2, 3]) {
            const z = C.place("deck", d, 600).z;
            verify(z < last);
            last = z;
        }
        compare(C.place("deck", 0, 600).dim, 0);
        verify(C.place("deck", 1, 600).dim > 0);
        compare(C.place("deck", -2, 300).x, -92);
        compare(C.place("deck", 1, 300).y, -8);
        compare(C.place("deck", 40, 600).opacity, 0);
    }
    // One wide slice, the rest narrow; together they fill the row.
    function test_slicesOneWide() {
        const s = C.slices(7, 1680, 3);
        compare(s.length, 7);
        let open = 0, sum = 0;
        for (let i = 0; i < s.length; i++) {
            if (s[i].open) {
                open++;
                compare(i, 3);
            }
            sum += s[i].width;
            if (i > 0)
                fuzzyCompare(s[i].x, s[i - 1].x + s[i - 1].width, 1e-9);
        }
        compare(open, 1);
        verify(sum <= 1680 + 1e-9);
        fuzzyCompare(s[3].width, 840, 1e-9);
        fuzzyCompare(s[0].width, 140, 1e-9);
        fuzzyCompare(C.slant(1680, 7), 80, 1e-9);
    }
    // Wider styles show more cards.
    function test_reachPerStyle() {
        compare(C.reach("cover"), 3);
        compare(C.reach("deck"), 3);
        compare(C.reach("slices"), 3);
        compare(C.reach("arc"), 2);
        verify(!C.visible("cover", 4));
    }
}

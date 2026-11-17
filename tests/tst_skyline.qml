import QtQuick
import QtTest
import "../modes/spiderman/lib/skyline.js" as K

TestCase {
    name: "Skyline"

    readonly property var sizes: [[1920, 1080], [1080, 1920], [1280, 800]]

    function ids(n) {
        const a = [];
        for (let i = 1; i <= n; i++)
            a.push(i);
        return a;
    }

    function test_deterministic() {
        for (const [W, H] of sizes) {
            const L = K.layout([1], 1, W, H, 0);
            compare(K.building(4, L.sw, L.sh), K.building(4, L.sw, L.sh));
            const hs = new Set();
            for (let id = 1; id <= 20; id++)
                hs.add(K.building(id, L.sw, L.sh).h);
            verify(hs.size > 1);
        }
    }

    function test_screenInsideBuilding() {
        for (const [W, H] of sizes) {
            const L = K.layout(ids(30), 31, W, H, 0);
            for (const it of L.items) {
                verify(it.sy >= it.y, "top " + it.id);
                verify(it.sy + L.sh <= it.y + it.h, "bottom " + it.id);
                verify(it.sx >= it.x && it.sx + L.sw <= it.x + it.w, "sides " + it.id);
            }
        }
    }

    function test_fewCentred() {
        for (const [W, H] of sizes) {
            const L = K.layout([1, 2], 2, W, H, 0);
            compare(L.items.length, 2);
            const mid = L.items.reduce((s, it) => s + it.x + it.w / 2, 0) / 2;
            verify(Math.abs(mid - W / 2) <= 1, "mid " + mid);
            for (const it of L.items)
                verify(it.x >= 0 && it.x + it.w <= W);
        }
    }

    function test_noOverlap() {
        for (const [W, H] of sizes) {
            const L = K.layout(ids(5), 5, W, H, 2);
            for (let i = 0; i + 1 < L.items.length; i++)
                verify(L.items[i].x + L.items[i].w <= L.items[i + 1].x);
        }
    }

    function test_scrollKeepsSelected() {
        for (const [W, H] of sizes) {
            const a = ids(14);
            for (let s = 0; s < a.length; s++) {
                const L = K.layout(a, 14, W, H, s), it = L.items[s];
                verify(it.x >= 0 && it.x + it.w <= W, "selected " + s);
                if (s === 0)
                    verify(L.items[0].x <= L.pitch);
                if (s === a.length - 1) {
                    const last = L.items[a.length - 1];
                    verify(last.x + last.w >= W - L.pitch);
                }
            }
        }
    }

    function test_hit() {
        for (const [W, H] of sizes) {
            const L = K.layout(ids(5), 5, W, H, 2), it = L.items[2];
            compare(K.hit(L, it.sx + L.sw / 2, it.sy + L.sh / 2), it.id);
            compare(K.hit(L, it.x + it.w / 2, (it.sy + L.sh + it.y + it.h) / 2), it.id);
            const top = Math.min(...L.items.map(b => b.y));
            compare(K.hit(L, W / 2, top - 5), 0);
        }
    }

    function test_gap() {
        for (const [W, H] of sizes) {
            const a = [1, 2, 3, 4], L = K.layout(a, 4, W, H, 1), p = L.items[1], q = L.items[2];
            compare(K.gapAt(L, (p.x + p.w + q.x) / 2, L.ground - 10), a[1] + 1);
            compare(K.gapAt(L, L.items[0].x - 5, L.ground - 10), 0);
            compare(K.gapAt(L, (p.x + p.w + q.x) / 2, L.ground + 10), 0);
        }
    }

    function test_halfBuilt() {
        for (const [W, H] of sizes) {
            const L = K.layout(ids(6), 6, W, H, 0), half = L.items[5];
            verify(half.half);
            for (const it of L.items.slice(0, 5)) {
                verify(!it.half);
                verify(half.h < it.h);
            }
        }
    }

    // Four buildings fit across a screen; a fifth makes the skyline slide.
    function test_fourAcross() {
        for (const [W, H] of sizes) {
            const four = K.layout(ids(4), 4, W, H, 0);
            for (const it of four.items)
                verify(it.x >= 0 && it.x + it.w <= W, "four " + it.id);
            const five = K.layout(ids(5), 5, W, H, 0);
            verify(five.items.some(it => it.x < 0 || it.x + it.w > W), "five slide");
            verify(four.sw >= W * 0.18, "screen " + four.sw);
        }
    }

    // Swinging along the street on a web: from hand point a to b round an
    // anchor up on a building, rising off the street in the middle, the web
    // never longer than at the start or end.
    function test_swing() {
        const a = Qt.point(100, 900), b = Qt.point(500, 900), c = Qt.point(300, 400);
        const s = K.swing(a, b, c, 0), e = K.swing(a, b, c, 1), m = K.swing(a, b, c, 0.5);
        fuzzyCompare(s.x, a.x, 1e-6);
        fuzzyCompare(s.y, a.y, 1e-6);
        fuzzyCompare(e.x, b.x, 1e-6);
        fuzzyCompare(e.y, b.y, 1e-6);
        verify(m.y < 900 - 40, "rises " + m.y);
        const rmax = Math.max(Math.hypot(a.x - c.x, a.y - c.y), Math.hypot(b.x - c.x, b.y - c.y));
        for (let t = 0; t <= 1.0001; t += 0.05) {
            const p = K.swing(a, b, c, t);
            verify(Math.hypot(p.x - c.x, p.y - c.y) <= rmax + 1e-6, "web " + t);
            verify(p.y <= 900 + 1e-6, "never below the street " + t);
            verify(!isNaN(p.angle));
        }
    }

    // The web goes to a roof corner between where he is and where he's
    // going, the one nearest the middle.
    function test_anchor() {
        for (const [W, H] of sizes) {
            const L = K.layout(ids(4), 4, W, H, 1), p = L.items[1], q = L.items[2];
            const x0 = p.x + p.w / 2, x1 = q.x + q.w / 2, an = K.anchorFor(L, x0, x1);
            verify(an.x > x0 && an.x < x1, "between " + an.x);
            const corners = [[p.x + p.w, p.y], [q.x, q.y]];
            verify(corners.some(([x, y]) => Math.abs(an.x - x) < 1e-6 && Math.abs(an.y - y) < 1e-6), "a facing corner");
            const back = K.anchorFor(L, x1, x0);
            verify(back.x > x0 && back.x < x1);
            const far = K.anchorFor(L, L.items[0].x + 10, L.items[3].x + 10);
            verify(far.x > L.items[0].x && far.x < L.items[3].x + 10);
        }
    }

    // From the street he jumps first, then swings on the web, then lands;
    // from mid-air he swings straight away.
    function test_leap() {
        const a = Qt.point(100, 900), b = Qt.point(500, 900), c = Qt.point(300, 400);
        const s = K.leap(a, b, c, 120, true, 0);
        fuzzyCompare(s.x, a.x, 1e-6);
        fuzzyCompare(s.y, a.y, 1e-6);
        compare(s.phase, "jump");
        let last = s.y, top = null;
        for (let t = 0.02; t <= 1.0001; t += 0.02) {
            const p = K.leap(a, b, c, 120, true, t);
            if (p.phase !== "jump") {
                top = top ?? last;
                continue;
            }
            verify(p.y <= last + 1e-6, "rising " + t);
            last = p.y;
        }
        fuzzyCompare(top, a.y - 120, 2);
        const phases = [];
        for (let t = 0; t <= 1.0001; t += 0.01) {
            const ph = K.leap(a, b, c, 120, true, t).phase;
            if (phases[phases.length - 1] !== ph)
                phases.push(ph);
        }
        compare(phases.join(","), "jump,swing,land");
        const e = K.leap(a, b, c, 120, true, 1);
        fuzzyCompare(e.x, b.x, 1e-6);
        fuzzyCompare(e.y, b.y, 1e-6);
        const air = K.leap(Qt.point(250, 700), b, c, 120, false, 0);
        compare(air.phase, "swing");
        fuzzyCompare(air.y, 700, 1e-6);
    }
}

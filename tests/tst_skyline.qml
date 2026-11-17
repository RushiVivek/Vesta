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

    // Spidey's hop between roofs: from a to b, dipping below both.
    function test_arc() {
        const a = Qt.point(100, 300), b = Qt.point(500, 300);
        const s = K.arc(a, b, 0), e = K.arc(a, b, 1), m = K.arc(a, b, 0.5);
        fuzzyCompare(s.x, a.x, 1e-6);
        fuzzyCompare(s.y, a.y, 1e-6);
        fuzzyCompare(e.x, b.x, 1e-6);
        fuzzyCompare(e.y, b.y, 1e-6);
        const d = 0.35 * 400;
        verify(Math.abs(m.y - 300 - d) <= d * 0.1, "dip " + (m.y - 300));
        const c = Qt.point(100, 200), m2 = K.arc(c, b, 0.5);
        verify(m2.y > 200 && m2.y > 300, "below both " + m2.y);
        verify(typeof m.angle === "number" && !isNaN(m.angle));
    }
}

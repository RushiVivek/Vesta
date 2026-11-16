import QtQuick
import QtTest
import "../services/lib/shatter.js" as S
import "../services/lib/power.js" as P

TestCase {
    name: "Shatter"

    readonly property var sizes: [[1920, 1080], [1080, 1920], [800, 600]]

    function test_layout() {
        const L = S.layout(1920, 1080, 1);
        compare(L.cx, 960);
        compare(L.cy, 540);
        fuzzyCompare(L.holeR, 85.32, 0.01);
        compare(L.edges.length, 7);
        const nominal = [-120, -60, 0, 60, 120, 180, 240];
        for (let i = 0; i < 7; i++)
            verify(Math.abs(L.edges[i] * 180 / Math.PI - nominal[i]) <= 6.001);
        fuzzyCompare(L.edges[6] - L.edges[0], 2 * Math.PI, 1e-9);
        for (let a = -3; a < 3; a += 0.05) {
            const r = S.rimRadius(L, a) / L.holeR;
            verify(r >= 0.6 && r <= 1.5, "rim " + r);
        }
    }

    // Shard i is where the ring's option i was.
    function test_orderMatchesRing() {
        for (const [w, h] of sizes) {
            const L = S.layout(w, h, 3), r = Math.min(w, h) * 0.3;
            for (let i = 0; i < 6; i++)
                compare(S.shardAt(L, L.cx + r * P.position(i).x, L.cy + r * P.position(i).y), i);
        }
    }

    function test_everyPointHasOneOwner() {
        for (const [w, h] of sizes) {
            const L = S.layout(w, h, 5), polys = [0, 1, 2, 3, 4, 5].map(i => S.shard(L, i));
            compare(S.shardAt(L, L.cx, L.cy), -1);
            for (let x = 7; x < w; x += 37)
                for (let y = 7; y < h; y += 37) {
                    const k = S.shardAt(L, x, y);
                    verify(k >= -1 && k <= 5);
                    if (k >= 0) {
                        verify(S.inside(polys[k], x, y), `${w}x${h} ${x},${y}`);
                        for (let j = 0; j < 6; j++)
                            if (j !== k)
                                verify(!S.inside(polys[j], x, y), `${w}x${h} ${x},${y} also in ${j}`);
                    } else {
                        verify(Math.hypot(x - L.cx, y - L.cy) <= L.holeR * 1.5);
                    }
                }
        }
    }

    function test_labelInsideItsShard() {
        for (const [w, h] of sizes) {
            const L = S.layout(w, h, 2);
            for (let i = 0; i < 6; i++) {
                const p = S.labelAt(L, i);
                compare(S.shardAt(L, p.x, p.y), i);
                verify(p.x > 60 && p.x < w - 60 && p.y > 30 && p.y < h - 30);
            }
        }
    }

    function test_fineCracksStayOnTheirShard() {
        for (const [w, h] of sizes) {
            const L = S.layout(w, h, 4);
            for (let i = 0; i < 6; i++) {
                const lines = S.fineCracks(L, i);
                if (w === 1920)
                    verify(lines.length >= 8, "shard " + i + " has " + lines.length);
                for (const line of lines) {
                    verify(line.length >= 2);
                    for (const p of line)
                        compare(S.shardAt(L, p.x, p.y), i);
                }
            }
        }
    }

    function test_holdCracks() {
        const L = S.layout(1920, 1080, 4), from = S.labelAt(L, 1);
        const len = lines => lines.reduce((s, l) => s + l.slice(1).reduce((t, p, k) => t + Math.hypot(p.x - l[k].x, p.y - l[k].y), 0), 0);
        compare(len(S.holdCracks(L, 1, from, 0)), 0);
        verify(len(S.holdCracks(L, 1, from, 0.5)) > 0);
        verify(len(S.holdCracks(L, 1, from, 1)) > len(S.holdCracks(L, 1, from, 0.5)));
        verify(S.holdCracks(L, 1, from, 1).length >= 6);
        const mouse = S.holdCracks(L, 1, from, 1);
        verify(mouse.some(l => l.r !== undefined), "rings join the cracks");
        for (const line of mouse) {
            if (line.r === undefined) {
                compare(line[0].x, from.x);     // mouse: from the pointer
                compare(line[0].y, from.y);
            }
            for (const p of line)
                compare(S.shardAt(L, p.x, p.y), 1);
        }
        // Rings come in as the hold grows: none at the start.
        verify(!S.holdCracks(L, 1, from, 0.05).some(l => l.r !== undefined));
        verify(S.holdCracks(L, 2, null, 1).length >= 4);
        for (const line of S.holdCracks(L, 2, null, 1).filter(l => l.r === undefined)) {       // key: from the rim
            const d = Math.hypot(line[0].x - L.cx, line[0].y - L.cy);
            verify(d <= L.holeR * 1.6);
            for (const p of line)
                compare(S.shardAt(L, p.x, p.y), 2);
        }
        // A pointer off the shard gives no cracks instead of throwing.
        compare(S.holdCracks(L, 1, { x: L.cx, y: L.cy }, 1).length, 0);
        compare(S.holdCracks(L, -1, null, 1).length, 0);
    }

    function test_seed() {
        compare(S.crack(S.layout(1920, 1080, 1), 0), S.crack(S.layout(1920, 1080, 1), 0));
        verify(JSON.stringify(S.crack(S.layout(1920, 1080, 1), 0)) !== JSON.stringify(S.crack(S.layout(1920, 1080, 2), 0)));
    }

    // The whole name fits on its shard, not just its centre, on any
    // opening (the bottom shard can be narrow on a small monitor).
    function test_labelBoxFits() {
        const boxes = { "800x600": [48, 22], "1280x720": [50, 23], "1920x1080": [72, 30], "1080x1920": [72, 30] };
        for (const key in boxes) {
            const [w, h] = key.split("x").map(Number), [hw, hh] = boxes[key];
            for (let seed = 1; seed <= 150; seed++) {
                const L = S.layout(w, h, seed);
                for (let i = 0; i < 6; i++) {
                    const p = S.labelAt(L, i, hw, hh);
                    for (const [dx, dy] of [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]])
                        compare(S.shardAt(L, p.x + dx * hw, p.y + dy * hh), i, `${key} seed ${seed} shard ${i}`);
                }
            }
        }
    }

    // Real cracks end on something: another crack, the hole's rim, a main
    // crack or the screen edge (the shard's outline), never in mid-air.
    function test_fineCracksEndOnSomething() {
        const segDist = (p, a, b) => {
            const dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
            const t = l > 0 ? Math.max(0, Math.min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l)) : 0;
            return Math.hypot(p.x - a.x - t * dx, p.y - a.y - t * dy);
        };
        const lineDist = (p, line) => {
            let d = Infinity;
            for (let k = 1; k < line.length; k++)
                d = Math.min(d, segDist(p, line[k - 1], line[k]));
            return d;
        };
        for (const [w, h] of sizes)
            for (let seed = 1; seed <= 5; seed++) {
                const L = S.layout(w, h, seed);
                for (let i = 0; i < 6; i++) {
                    const poly = S.shard(L, i), lines = S.fineCracks(L, i);
                    for (let n = 0; n < lines.length; n++)
                        for (const p of [lines[n][0], lines[n][lines[n].length - 1]]) {
                            let d = lineDist(p, poly);
                            for (let m = 0; m < lines.length; m++)
                                if (m !== n)
                                    d = Math.min(d, lineDist(p, lines[m]));
                            verify(d <= 6, `${w}x${h} seed ${seed} shard ${i} line ${n} ends ${d.toFixed(1)} px from anything`);
                        }
                }
            }
    }
}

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
        for (const line of S.holdCracks(L, 1, from, 1)) {
            compare(line[0].x, from.x);     // mouse: from the pointer
            compare(line[0].y, from.y);
            for (const p of line)
                compare(S.shardAt(L, p.x, p.y), 1);
        }
        verify(S.holdCracks(L, 2, null, 1).length >= 4);
        for (const line of S.holdCracks(L, 2, null, 1)) {       // key: from the rim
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

    // A branch or a ray starts on the edge it breaks from (a main crack or
    // the hole's rim): only the broken rings may float.
    function test_fineCracksStartOnAnEdge() {
        const segDist = (p, a, b) => {
            const dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
            const t = l > 0 ? Math.max(0, Math.min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l)) : 0;
            return Math.hypot(p.x - a.x - t * dx, p.y - a.y - t * dy);
        };
        for (const [w, h] of sizes)
            for (let seed = 1; seed <= 5; seed++) {
                const L = S.layout(w, h, seed);
                for (let i = 0; i < 6; i++) {
                    const poly = S.shard(L, i), lines = S.fineCracks(L, i);
                    let loose = 0;
                    for (const line of lines) {
                        let d = Infinity;
                        for (let k = 1; k < poly.length; k++)
                            d = Math.min(d, segDist(line[0], poly[k - 1], poly[k]));
                        if (d > 6)
                            loose++;
                    }
                    verify(loose <= 3, `${w}x${h} seed ${seed} shard ${i}: ${loose} cracks start in mid-air`);
                }
            }
    }

    // A crack is drawn as a ragged edge that narrows to a point.
    function test_ribbon() {
        const line = [{ x: 0, y: 0 }, { x: 50, y: 5 }, { x: 100, y: 0 }, { x: 150, y: 8 }];
        const r = S.ribbon(line, 4, 1);
        compare(r.length, 2 * line.length + 1);
        compare(r[0], r[r.length - 1]);
        // Its far end comes to the line's end; its start is about 4 px across.
        compare(r[line.length - 1], line[line.length - 1]);
        const across = Math.hypot(r[0].x - r[r.length - 2].x, r[0].y - r[r.length - 2].y);
        verify(across > 1.5 && across < 6.5, across);
        compare(S.ribbon([], 4, 1), []);
    }

    // The pieces that fill the hole again cover it, each point once.
    function test_holePieces() {
        for (const [w, h] of sizes) {
            const L = S.layout(w, h, 6), pieces = S.holePieces(L);
            verify(pieces.length >= 8 && pieces.length <= 16, pieces.length);
            for (let x = L.cx - L.holeR * 1.5; x < L.cx + L.holeR * 1.5; x += 7)
                for (let y = L.cy - L.holeR * 1.5; y < L.cy + L.holeR * 1.5; y += 7) {
                    if (S.shardAt(L, x, y) !== -1)
                        continue;
                    const owners = pieces.filter(p => S.inside(p.poly, x, y)).length;
                    verify(owners <= 1, `${x},${y} in ${owners} pieces`);
                    // A point on a slice's edge may fall between two.
                    if (owners === 0)
                        verify(pieces.some(p => S.inside(p.poly, x + 0.5, y + 0.3) || S.inside(p.poly, x - 0.4, y - 0.5)), `${x},${y} in no piece`);
                }
        }
    }

    // A shard that bursts breaks into small pieces that make up the shard:
    // each one on it, and between them they cover it.
    function test_shardPieces() {
        for (const [w, h] of sizes) {
            const L = S.layout(w, h, 7);
            for (let i = 0; i < 6; i++) {
                for (const from of [null, S.labelAt(L, i)]) {
                    const pieces = S.shardPieces(L, i, from);
                    verify(pieces.length >= 12 && pieces.length <= 90, `${w}x${h} shard ${i}: ${pieces.length}`);
                    for (const p of pieces) {
                        verify(p.poly.length >= 4);
                        compare(S.shardAt(L, p.c.x, p.c.y), i);
                    }
                    let inShard = 0, covered = 0;
                    for (let x = 5; x < w; x += 23)
                        for (let y = 5; y < h; y += 23) {
                            if (S.shardAt(L, x, y) !== i)
                                continue;
                            inShard++;
                            if (pieces.some(p => S.inside(p.poly, x, y)))
                                covered++;
                        }
                    verify(covered >= inShard * 0.97, `${w}x${h} shard ${i}: ${covered} of ${inShard}`);
                }
            }
        }
    }
}

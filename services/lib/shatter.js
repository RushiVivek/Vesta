.pragma library

// The geometry of the broken-screen power menu (Spider-Man mode): a jagged
// hole in the middle of the screen and six shards round it, one per power
// action, clockwise from the top like the ring. No drawing here. Points are
// {x, y} in screen pixels; angles are radians, 0 = right, clockwise (y down).

var SHARDS = 6;
var RIM_STEPS = 7;      // rim corners per shard
var CRACK_STEPS = 9;    // segments in a main crack

// A repeatable 0-1 number for `n`, different for each layout seed.
function rnd(L, n) {
    const x = Math.sin(n * 127.1 + L.seed * 311.7 + 74.7) * 43758.5453;
    return x - Math.floor(x);
}

function at(L, r, a) {
    return { x: L.cx + r * Math.cos(a), y: L.cy + r * Math.sin(a) };
}

// Distance from the centre to the screen edge in direction `a`.
function far(L, a) {
    const dx = Math.cos(a), dy = Math.sin(a);
    let k = Infinity;
    if (dx > 1e-12) k = Math.min(k, (L.w - L.cx) / dx);
    if (dx < -1e-12) k = Math.min(k, -L.cx / dx);
    if (dy > 1e-12) k = Math.min(k, (L.h - L.cy) / dy);
    if (dy < -1e-12) k = Math.min(k, -L.cy / dy);
    return k;
}

function onScreen(L, p) {
    return { x: Math.min(L.w, Math.max(0, p.x)), y: Math.min(L.h, Math.max(0, p.y)) };
}

// The whole broken screen for a w x h monitor. `seed` varies the crack
// pattern; which shard is which action never varies.
function layout(w, h, seed) {
    const L = { w: w, h: h, cx: w / 2, cy: h / 2, holeR: 0.079 * Math.min(w, h), edges: [], seed: Number(seed) || 0 };
    for (let i = 0; i < SHARDS; i++)
        L.edges.push((-120 + 60 * i + (rnd(L, i + 1) - 0.5) * 12) * Math.PI / 180);
    L.edges.push(L.edges[0] + 2 * Math.PI);

    // The hole's rim: a jagged ring of corners, one exactly on each main crack.
    L.rim = [];
    for (let i = 0; i < SHARDS; i++)
        for (let k = 0; k < RIM_STEPS; k++) {
            const a = L.edges[i] + (L.edges[i + 1] - L.edges[i]) * k / RIM_STEPS;
            const r = 1 + 0.18 * Math.sin(5 * a + L.seed) + 0.1 * Math.sin(11 * a + 2 * L.seed) + 0.24 * (rnd(L, 300 + i * RIM_STEPS + k) - 0.5);
            L.rim.push({ a: a, r: L.holeR * r });
        }

    L.cracks = [];
    for (let i = 0; i < SHARDS; i++)
        L.cracks.push(makeCrack(L, i));
    L.polys = [];
    for (let i = 0; i < SHARDS; i++)
        L.polys.push(makeShard(L, i));
    return L;
}

function makeCrack(L, i) {
    const a = L.edges[i], r0 = L.rim[i * RIM_STEPS].r, end = far(L, a), len = end - r0, pts = [at(L, r0, a)];
    for (let k = 1; k < CRACK_STEPS; k++) {
        const r = r0 + len * (k + 0.5 * (rnd(L, 500 + i * 17 + k) - 0.5)) / CRACK_STEPS;
        // Kinks get smaller toward the screen edge, so the crack ends where it aims.
        const off = (rnd(L, i * 17 + k) - 0.5) * len * 0.09 * Math.min(1, (CRACK_STEPS - k) / 2.5);
        const p = at(L, r, a);
        pts.push(onScreen(L, { x: p.x - Math.sin(a) * off, y: p.y + Math.cos(a) * off }));
    }
    pts.push(onScreen(L, at(L, end, a)));
    return pts;
}

// The screen corners passed going clockwise from angle a0 to a1.
function corners(L, a0, a1) {
    const out = [];
    for (const [sx, sy] of [[1, -1], [1, 1], [-1, 1], [-1, -1]]) {
        let c = Math.atan2(sy * L.h / 2, sx * L.w / 2);
        while (c <= a0) c += 2 * Math.PI;
        while (c - 2 * Math.PI > a0) c -= 2 * Math.PI;
        if (c < a1)
            out.push({ a: c, x: sx > 0 ? L.w : 0, y: sy > 0 ? L.h : 0 });
    }
    out.sort((p, q) => p.a - q.a);
    return out.map(p => ({ x: p.x, y: p.y }));
}

function makeShard(L, i) {
    const j = (i + 1) % SHARDS;
    let pts = L.cracks[i].slice();
    pts = pts.concat(corners(L, L.edges[i], L.edges[i + 1]));
    pts = pts.concat(L.cracks[j].slice().reverse());
    for (let k = RIM_STEPS - 1; k > 0; k--) {
        const v = L.rim[i * RIM_STEPS + k];
        pts.push(at(L, v.r, v.a));
    }
    pts.push(pts[0]);
    return pts;
}

// The jagged hole's radius in direction `angle`.
function rimRadius(L, angle) {
    const turn = 2 * Math.PI, n = L.rim.length;
    let a = angle;
    while (a < L.edges[0]) a += turn;
    while (a >= L.edges[0] + turn) a -= turn;
    for (let k = 0; k < n; k++) {
        const p = L.rim[k], q = L.rim[(k + 1) % n], qa = k + 1 < n ? q.a : q.a + turn;
        if (a <= qa) {
            // Where the ray meets the straight side between the two corners.
            const d = p.r * Math.sin(a - p.a) + q.r * Math.sin(qa - a);
            return d > 1e-9 ? p.r * q.r * Math.sin(qa - p.a) / d : p.r;
        }
    }
    return L.rim[0].r;
}

// The crack that starts shard i (6 is 0 again), from the rim to the screen edge.
function crack(L, i) {
    return L.cracks[((i % SHARDS) + SHARDS) % SHARDS];
}

// Shard i's closed outline: out along its crack, round the screen edge, back
// down the next crack, back along the rim.
function shard(L, i) {
    return L.polys[i];
}

// The middle direction of shard i.
function mid(L, i) {
    return (L.edges[i] + L.edges[i + 1]) / 2;
}

function inside(poly, x, y) {
    let hit = false;
    for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
        const a = poly[i], b = poly[j];
        if ((a.y > y) !== (b.y > y) && x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x)
            hit = !hit;
    }
    return hit;
}

// Which shard the point is on: 0-5, or -1 in the hole.
function shardAt(L, x, y) {
    const dx = x - L.cx, dy = y - L.cy, a = Math.atan2(dy, dx);
    if (Math.hypot(dx, dy) < rimRadius(L, a))
        return -1;
    for (let i = 0; i < SHARDS; i++)
        if (inside(L.polys[i], x, y))
            return i;
    // Exactly on an outline or off the screen: go by direction.
    let b = a;
    while (b < L.edges[0]) b += 2 * Math.PI;
    for (let i = 0; i < SHARDS; i++)
        if (b < L.edges[i + 1])
            return i;
    return SHARDS - 1;
}

// Where shard i's name is centred. With the label's half width and height
// (hw, hh), the first spot along the shard's middle where the whole box is
// on the shard; else, or without them, 56% of the way out.
function labelAt(L, i, hw, hh) {
    const a = mid(L, i), place = f => {
        const p = at(L, f * far(L, a), a);
        return { x: Math.min(L.w - 61, Math.max(61, p.x)), y: Math.min(L.h - 31, Math.max(31, p.y)) };
    };
    if (hw > 0 && hh > 0)
        for (const f of [0.56, 0.62, 0.5, 0.68, 0.45, 0.74, 0.8, 0.4]) {
            const p = place(f);
            let fits = true;
            for (const [dx, dy] of [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]])
                if (shardAt(L, p.x + dx * hw, p.y + dy * hh) !== i) {
                    fits = false;
                    break;
                }
            if (fits)
                return p;
        }
    return place(0.56);
}

// Inside the outline, and at least `margin` px from it.
function safe(poly, x, y, margin) {
    if (!inside(poly, x, y))
        return false;
    return margin <= 0 || (inside(poly, x + margin, y) && inside(poly, x - margin, y) && inside(poly, x, y + margin) && inside(poly, x, y - margin));
}

// The line cut off where it would leave the outline: [] when it starts outside.
function clip(poly, pts, margin) {
    if (!pts.length || !safe(poly, pts[0].x, pts[0].y, margin))
        return [];
    const out = [pts[0]];
    for (let k = 1; k < pts.length; k++) {
        const a = pts[k - 1], b = pts[k], n = Math.max(1, Math.ceil(Math.hypot(b.x - a.x, b.y - a.y) / 1.5));
        let last = null;
        for (let s = 1; s <= n; s++) {
            const p = { x: a.x + (b.x - a.x) * s / n, y: a.y + (b.y - a.y) * s / n };
            if (!safe(poly, p.x, p.y, margin)) {
                if (last)
                    out.push(last);
                return out;
            }
            last = p;
        }
        out.push(b);
    }
    return out;
}

function lengthOf(line) {
    let d = 0;
    for (let k = 1; k < line.length; k++)
        d += Math.hypot(line[k].x - line[k - 1].x, line[k].y - line[k - 1].y);
    return d;
}

// A kinked line from `p` heading `angle` for `len` px, in steps of about
// `step`; `bend` (radians) is how far it has curved by its end.
function jag(L, n, p, angle, len, step, bend) {
    const pts = [p];
    let x = p.x, y = p.y, done = 0;
    for (let k = 0; done < len; k++) {
        const d = Math.min(len - done, step * (0.6 + 0.8 * rnd(L, n * 13 + k)));
        const a = angle + bend * (done / len) + (rnd(L, n * 29 + k + 7) - 0.5) * 0.5;
        x += d * Math.cos(a);
        y += d * Math.sin(a);
        done += d;
        pts.push({ x: x, y: y });
    }
    return pts;
}

// Cut a line to the shard, `margin` px clear of its outline: a start on
// the outline (a crack leaving the rim or a main crack) moves along just
// far enough to be clear, so it still meets that edge; the end stops at
// the outline.
function onShard(poly, line, margin) {
    if (line.length < 2)
        return [];
    let a = line[0], k = 1;
    while (k < line.length && !safe(poly, a.x, a.y, margin)) {
        const b = line[k], d = Math.max(1, Math.hypot(b.x - a.x, b.y - a.y));
        let f = 0;
        while (f < 1 && !safe(poly, a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f, margin))
            f += 1 / d;
        if (f < 1) {
            a = { x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f };
            break;
        }
        a = b;
        k++;
    }
    return clip(poly, [a].concat(line.slice(k)), margin);
}

// The smaller cracks that belong to shard i: branches off its two main
// cracks, rays from the hole's rim and broken rings round the hole. A
// branch or ray starts on its edge. Each is cut off inside the shard, so
// none can be drawn over a gap. A list of lines, each from where it starts
// to where it runs out.
function fineCracks(L, i) {
    const poly = L.polys[i], e0 = L.edges[i], e1 = L.edges[i + 1], s = Math.min(L.w, L.h) / 1080, out = [];
    const keep = pts => {
        const line = onShard(poly, pts, 2.5);
        if (line.length > 1 && lengthOf(line) > 12 * s)
            out.push(line);
    };

    for (const side of [0, 1]) {
        const c = crack(L, i + side), dir = side ? -1 : 1, a = side ? e1 : e0;
        for (const k of [2, 4, 6]) {
            const b = a + dir * (0.45 + 0.5 * rnd(L, i * 9 + k + side));
            const len = (80 + 190 * rnd(L, i * 5 + k * 3 + side + 40)) * s;
            keep(jag(L, i * 100 + k * 7 + side, c[k], b, len, 45 * s, -dir * 0.4));
        }
    }
    const rays = 6;
    for (let k = 0; k < rays; k++) {
        const a = e0 + (e1 - e0) * (k + 0.5 + 0.5 * (rnd(L, i * 7 + k + 60) - 0.5)) / rays;
        const len = Math.min(far(L, a) * 0.5, (60 + 280 * rnd(L, i * 7 + k)) * s);
        keep(jag(L, i * 100 + k + 50, at(L, rimRadius(L, a), a), a, len, 50 * s, 0));
    }
    for (const ring of [1.55, 2.2, 3.1]) {
        if (rnd(L, i * 3 + ring * 10) < 0.2)
            continue;
        const from = e0 + (e1 - e0) * 0.35 * rnd(L, i + ring * 20), to = e1 - (e1 - e0) * 0.35 * rnd(L, i + ring * 30);
        const seg = [];
        for (let a = from; a < to; a += 0.11)
            seg.push(at(L, L.holeR * ring * (0.93 + 0.14 * rnd(L, a * 31 + ring)), a));
        keep(seg);
    }
    return out;
}

// The cracks a full hold on shard i makes, each cut off at the shard's
// outline. `from` is the pointer (a point on the shard) for a mouse hold,
// or null for a key hold, which starts on the hole's rim.
function holdPaths(L, i, from) {
    if (!L || i < 0 || i >= SHARDS)
        return [];
    const poly = L.polys[i], reach = L.w + L.h, s = Math.min(L.w, L.h) / 1080, out = [];
    const add = (start, a, n) => {
        const line = clip(poly, jag(L, n, start, a, reach, 70 * s, 0), 0);
        if (line.length > 1)
            out.push(line);
    };
    if (from) {
        const n = 11;
        for (let k = 0; k < n; k++)
            add(from, 2 * Math.PI * (k + 0.6 * (rnd(L, 900 + i * 31 + k) - 0.5)) / n, 700 + i * 31 + k);
    } else {
        const n = 7;
        for (let k = 0; k < n; k++) {
            const a = L.edges[i] + (L.edges[i + 1] - L.edges[i]) * (k + 0.5) / n;
            const line = onShard(poly, jag(L, 800 + i * 31 + k, at(L, rimRadius(L, a), a), a, reach, 70 * s, 0), 1);
            if (line.length > 1)
                out.push(line);
        }
    }
    return out;
}

// A crack drawn as a broken edge rather than a line: a closed outline round
// `line`, `width` px across where it starts, ragged, and narrowing to a
// point where it runs out. `n` varies the raggedness.
function ribbon(line, width, n) {
    if (!line || line.length < 2)
        return [];
    const total = lengthOf(line), left = [], right = [];
    let done = 0;
    for (let k = 0; k < line.length; k++) {
        if (k > 0)
            done += Math.hypot(line[k].x - line[k - 1].x, line[k].y - line[k - 1].y);
        const a = line[Math.max(0, k - 1)], b = line[Math.min(line.length - 1, k + 1)];
        const dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || 1;
        const f = total > 0 ? done / total : 1;
        const x = Math.sin(n * 12.9898 + k * 78.233) * 43758.5453, wob = 0.55 + 0.9 * (x - Math.floor(x));
        const hw = k === line.length - 1 ? 0 : width / 2 * Math.pow(1 - f, 0.6) * wob;
        left.push({ x: line[k].x - dy / d * hw, y: line[k].y + dx / d * hw });
        right.push({ x: line[k].x + dy / d * hw, y: line[k].y - dx / d * hw });
    }
    const poly = left.concat(right.reverse());
    poly.push(poly[0]);
    return poly;
}

// The hole cut into the pieces of glass that fill it again when the menu
// closes: slices from a point near the middle out to the rim, each a few
// rim corners wide. [{ poly, c (its middle), a (its direction) }].
function holePieces(L) {
    const n = L.rim.length, c = { x: L.cx + (rnd(L, 1500) - 0.5) * L.holeR * 0.3, y: L.cy + (rnd(L, 1501) - 0.5) * L.holeR * 0.3 };
    const out = [];
    for (let k = 0; k < n;) {
        const size = Math.min(n - k, 3 + Math.floor(rnd(L, 1600 + k) * 3));
        const poly = [c];
        for (let m = k; m <= k + size; m++) {
            const v = L.rim[m % n];
            poly.push(at(L, v.r, v.a));
        }
        poly.push(c);
        let x = 0, y = 0;
        for (let m = 0; m < poly.length - 1; m++) {
            x += poly[m].x;
            y += poly[m].y;
        }
        x /= poly.length - 1;
        y /= poly.length - 1;
        out.push({ poly: poly, c: { x: x, y: y }, a: Math.atan2(y - L.cy, x - L.cx) });
        k += size;
    }
    return out;
}

// Shard i broken into small pieces, for when its action runs: slices
// fanning out from `from` (where it was pressed; null for its middle), each
// cut across once or twice. They fit together into the shard.
// [{ poly, c (its middle), a (its direction from `from`), d (how far) }].
function shardPieces(L, i, from) {
    const s = Math.min(L.w, L.h) / 1080, c = from ? { x: from.x, y: from.y } : labelAt(L, i);
    // The outline with no side longer than 50 px, so slices stay small.
    const src = L.polys[i], ring = [];
    for (let k = 0; k + 1 < src.length; k++) {
        const a = src[k], b = src[k + 1], n = Math.max(1, Math.ceil(Math.hypot(b.x - a.x, b.y - a.y) / (50 * s)));
        for (let m = 0; m < n; m++)
            ring.push({ x: a.x + (b.x - a.x) * m / n, y: a.y + (b.y - a.y) * m / n });
    }
    // Group neighbouring outline points into slices about 0.32 rad wide.
    const angle = p => Math.atan2(p.y - c.y, p.x - c.x), out = [];
    let start = 0;
    const cuts = [0];
    for (let k = 1; k < ring.length; k++) {
        let d = angle(ring[k]) - angle(ring[start]);
        while (d > Math.PI) d -= 2 * Math.PI;
        while (d < -Math.PI) d += 2 * Math.PI;
        if (Math.abs(d) >= 0.32 * (0.7 + 0.6 * rnd(L, 2100 + i * 97 + k)) || k - start >= 12) {
            cuts.push(k);
            start = k;
        }
    }
    const lerp = (p, f) => ({ x: c.x + (p.x - c.x) * f, y: c.y + (p.y - c.y) * f });
    const add = poly => {
        if (poly.length < 3)
            return;
        let x = 0, y = 0;
        for (const p of poly) {
            x += p.x;
            y += p.y;
        }
        x /= poly.length;
        y /= poly.length;
        const closed = poly.concat([poly[0]]);
        out.push({ poly: closed, c: { x: x, y: y }, a: Math.atan2(y - c.y, x - c.x), d: Math.hypot(x - c.x, y - c.y) });
    };
    for (let n = 0; n < cuts.length; n++) {
        const from_ = cuts[n], to = n + 1 < cuts.length ? cuts[n + 1] : ring.length;
        const pts = [];
        for (let k = from_; k <= to; k++)
            pts.push(ring[k % ring.length]);
        // Cut across at one or two distances from the middle.
        const f1 = 0.32 + 0.12 * rnd(L, 2300 + i * 97 + n), f2 = 0.66 + 0.12 * rnd(L, 2400 + i * 97 + n);
        const bands = rnd(L, 2500 + i * 97 + n) < 0.5 ? [0, f1, 1] : [0, f1, f2, 1];
        for (let b = 0; b + 1 < bands.length; b++) {
            const inner = pts.map(p => lerp(p, bands[b])), outer = pts.map(p => lerp(p, bands[b + 1]));
            add(bands[b] === 0 ? [c].concat(outer) : outer.concat(inner.slice().reverse()));
        }
    }
    return out;
}

// Each line shortened to `progress` (0-1) of its length.
function grow(paths, progress) {
    const t = Math.min(1, Math.max(0, Number(progress) || 0)), out = [];
    if (t <= 0)
        return out;
    for (const line of paths) {
        const want = lengthOf(line) * t, pts = [line[0]];
        let done = 0;
        for (let k = 1; k < line.length; k++) {
            const a = line[k - 1], b = line[k], d = Math.hypot(b.x - a.x, b.y - a.y);
            if (done + d >= want) {
                const f = d > 0 ? (want - done) / d : 0;
                if (f < 1)
                    pts.push({ x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f });
                else
                    pts.push(b);
                break;
            }
            pts.push(b);
            done += d;
        }
        if (pts.length > 1)
            out.push(pts);
    }
    return out;
}

// The hold cracks as far as the hold has got.
function holdCracks(L, i, from, progress) {
    return grow(holdPaths(L, i, from), progress);
}

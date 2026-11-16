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

// The point where a crack (a line running outward) first gets `r` from
// the centre (cx, cy), or null if it never does.
function along(line, cx, cy, r) {
    let prev = Math.hypot(line[0].x - cx, line[0].y - cy);
    if (prev >= r)
        return null;
    for (let k = 1; k < line.length; k++) {
        const d = Math.hypot(line[k].x - cx, line[k].y - cy);
        if (d >= r) {
            const f = (r - prev) / (d - prev), a = line[k - 1], b = line[k];
            return { x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f };
        }
        prev = d;
    }
    return null;
}

// A ring crack from p to q (points on two neighbouring cracks): a slightly
// kinked chord, as glass breaks between the cracks running out from a hit.
function chord(L, n, p, q) {
    const pts = [p], dx = q.x - p.x, dy = q.y - p.y, len = Math.hypot(dx, dy);
    const steps = Math.max(1, Math.round(len / 28));
    for (let k = 1; k < steps; k++) {
        const f = k / steps, off = (rnd(L, n * 17 + k) - 0.5) * Math.min(14, len * 0.08);
        pts.push({ x: p.x + dx * f - dy / len * off, y: p.y + dy * f + dx / len * off });
    }
    pts.push(q);
    return pts;
}

// A crack running straight out from (cx, cy) at angle `a`, from radius r0
// until it leaves the shard: jagged, but always moving outward.
function ray(L, n, poly, cx, cy, a, r0, step) {
    const pts = [];
    let r = r0, b = a;
    for (let k = 0; r < L.w + L.h; k++) {
        pts.push({ x: cx + r * Math.cos(b), y: cy + r * Math.sin(b) });
        r += step * (0.7 + 0.6 * rnd(L, n * 13 + k));
        b = a + (rnd(L, n * 29 + k + 7) - 0.5) * 0.06;
    }
    return clip(poly, pts, 0);
}

// A spider-web of cracks round (cx, cy): `spokes` (lines running outward,
// in order round it) joined by ring cracks between each neighbouring pair,
// denser near the middle. Each ring is listed from spoke k toward k+1 and
// carries `ring` (its index) and `r` (its radius).
function web(L, n, spokes, cx, cy, radii, chance) {
    const out = [];
    for (let j = 0; j < radii.length; j++)
        for (let k = 0; k + 1 < spokes.length; k++) {
            if (rnd(L, n + j * 31 + k * 7) > chance(j))
                continue;
            const jit = r => r * (1 + (rnd(L, n + j * 13 + k * 3 + r) - 0.5) * 0.12);
            const p = along(spokes[k], cx, cy, jit(radii[j])), q = along(spokes[k + 1], cx, cy, jit(radii[j]));
            if (!p || !q)
                continue;
            const line = chord(L, n + j * 101 + k, p, q);
            line.ring = j;
            line.r = radii[j];
            out.push(line);
        }
    return out;
}

// Cut a line to the shard, `margin` px clear of its outline: a start on
// the outline moves along until it is clear; the end stops at the outline.
function onShard(poly, line, margin) {
    if (line.length < 2)
        return [];
    let a = line[0], k = 1;
    while (k < line.length && !safe(poly, a.x, a.y, margin)) {
        const b = line[k], d = Math.hypot(b.x - a.x, b.y - a.y);
        if (d <= 1 || safe(poly, b.x, b.y, margin)) {
            // Step toward b until clear.
            let f = 0;
            while (f < 1 && !safe(poly, a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f, margin))
                f += Math.min(1, 1 / Math.max(1, d));
            if (f >= 1) {
                a = b;
                k++;
                continue;
            }
            a = { x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f };
            break;
        }
        a = b;
        k++;
    }
    const cut = clip(poly, [a].concat(line.slice(k)), margin);
    cut.ring = line.ring;
    cut.r = line.r;
    return cut;
}

// The smaller cracks that belong to shard i: cracks running out from the
// hole to the screen edge, and ring cracks joining them, as glass breaks
// round a hit. Every crack ends on another one, the hole or the shard's
// edge, and is cut off inside the shard, so none crosses a gap.
function fineCracks(L, i) {
    const poly = L.polys[i], e0 = L.edges[i], e1 = L.edges[i + 1], s = Math.min(L.w, L.h) / 1080, out = [];
    const spokes = [L.cracks[i]], n = 3;
    for (let k = 1; k <= n; k++) {
        const a = e0 + (e1 - e0) * (k + 0.5 * (rnd(L, i * 7 + k + 60) - 0.5)) / (n + 1);
        const r = ray(L, i * 100 + k, poly, L.cx, L.cy, a, rimRadius(L, a) + 3, 46 * s);
        if (r.length > 1)
            spokes.push(r);
    }
    spokes.push(L.cracks[(i + 1) % SHARDS]);
    for (let k = 1; k + 1 < spokes.length; k++) {
        const line = onShard(poly, spokes[k], 2.5);
        if (line.length > 1)
            out.push(line);
    }
    const radii = [], far0 = Math.max(far(L, e0), far(L, e1));
    for (let r = L.holeR * 1.5; r < far0; r *= 1.42)
        radii.push(r);
    for (const line of web(L, 1000 + i * 97, spokes, L.cx, L.cy, radii, j => j < 3 ? 0.95 : j < 5 ? 0.7 : 0.45)) {
        // Start from the inner crack, clear of the shard's edge.
        const cut = onShard(poly, line[0] && !safe(poly, line[0].x, line[0].y, 2.5) ? line.slice().reverse() : line, 2.5);
        if (cut.length > 1 && lengthOf(cut) > 8 * s)
            out.push(cut);
    }
    return anchored(poly, out, 5);
}

function segDist(p, a, b) {
    const dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
    const t = l > 0 ? Math.max(0, Math.min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l)) : 0;
    return Math.hypot(p.x - a.x - t * dx, p.y - a.y - t * dy);
}

function lineDist(p, line) {
    let d = Infinity;
    for (let k = 1; k < line.length; k++)
        d = Math.min(d, segDist(p, line[k - 1], line[k]));
    return d;
}

// Only the cracks whose two ends are on something (the outline or another
// kept crack, within `tol` px): dropping one can leave another loose, so
// repeat until none is.
function anchored(poly, lines, tol) {
    let keep = lines.slice();
    for (let changed = true; changed;) {
        changed = false;
        keep = keep.filter((line, n) => {
            for (const p of [line[0], line[line.length - 1]]) {
                if (lineDist(p, poly) <= tol)
                    continue;
                if (keep.some((other, m) => m !== n && lineDist(p, other) <= tol))
                    continue;
                changed = true;
                return false;
            }
            return true;
        });
    }
    return keep;
}

// The cracks a full hold on shard i makes, each cut off at the shard's
// outline: cracks running out from where it is pressed, and rings joining
// them. `from` is the pointer (a point on the shard) for a mouse hold, or
// null for a key hold, which starts on the hole's rim. A ring carries `r`,
// how far out it is: it appears once the hold has grown that far.
function holdPaths(L, i, from) {
    if (!L || i < 0 || i >= SHARDS)
        return [];
    const poly = L.polys[i], s = Math.min(L.w, L.h) / 1080;
    const spokes = [];
    let cx = L.cx, cy = L.cy;
    if (from) {
        if (!safe(poly, from.x, from.y, 0))
            return [];
        cx = from.x;
        cy = from.y;
        const n = 11;
        for (let k = 0; k <= n; k++) {
            const a = 2 * Math.PI * ((k % n) + 0.6 * (rnd(L, 900 + i * 31 + (k % n)) - 0.5)) / n;
            const line = ray(L, 700 + i * 31 + (k % n), poly, cx, cy, a, 0, 34 * s);
            if (line.length > 1)
                line[0] = { x: from.x, y: from.y };
            spokes.push(line);
        }
    } else {
        const n = 7;
        for (let k = 0; k < n; k++) {
            const a = L.edges[i] + (L.edges[i + 1] - L.edges[i]) * (k + 0.5) / n;
            spokes.push(onShard(poly, ray(L, 800 + i * 31 + k, poly, L.cx, L.cy, a, rimRadius(L, a) + 3, 40 * s), 0));
        }
    }
    const out = spokes.slice(0, from ? spokes.length - 1 : spokes.length).filter(l => l.length > 1);
    const radii = [];
    for (let r = (from ? 26 : L.holeR * 1.7) * s; r < (L.w + L.h) / 3; r *= from ? 1.7 : 1.5)
        radii.push(r);
    for (const line of web(L, 5000 + i * 97, spokes, cx, cy, radii, j => j < 4 ? 0.9 : 0.6)) {
        const cut = onShard(poly, line, 0);
        if (cut.length > 1)
            out.push(cut);
    }
    return anchored(poly, out, 5);
}

// The cracks as far as a hold of `progress` (0-1) has got: a crack
// running out grows to that share of its length; a ring (with `r`) grows
// across once the cracks it joins have reached it.
function grow(paths, progress) {
    const t = Math.min(1, Math.max(0, Number(progress) || 0)), out = [];
    if (t <= 0)
        return out;
    let reach = 0;
    for (const line of paths)
        if (line.r === undefined)
            reach = Math.max(reach, lengthOf(line));
    for (const line of paths) {
        const share = line.r === undefined ? t : Math.min(1, Math.max(0, (t * reach - line.r) / (0.12 * reach)));
        if (share <= 0)
            continue;
        const want = lengthOf(line) * share, pts = [line[0]];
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
        if (pts.length > 1) {
            pts.r = line.r;
            out.push(pts);
        }
    }
    return out;
}

// The hold cracks as far as the hold has got.
function holdCracks(L, i, from, progress) {
    return grow(holdPaths(L, i, from), progress);
}

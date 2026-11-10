import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// He fires a web at each top corner of the panel; each bursts where it hits
// and leaves a cobweb sticking the panel to the bar. Then he drops out of
// sight. The set's projectile and burst frames when it has them, else a
// plain web line; without him the cobwebs just splat in. Its last pose (two
// cobwebs) is held while the panel is open.
SpriteMove {
    duration: 450

    function pose(c, t) {
        const v = Tt.ease((t - c.t0) / duration);
        const b = c.body;
        const corners = [{ x: b.x, y: b.y, corner: "tl" }, { x: b.x + b.w, y: b.y, corner: "tr" }];
        const target = { dx: 0, dy: 0, angle: 0, px: 0, py: 0 };
        if (!c.figure) {
            return {
                role: "", by: "feet", x: 0, y: 0, angle: 0, alpha: 1, face: 1, lines: [], splats: [], word: null,
                cobwebs: corners.map(k => Object.assign({ t: v }, k)), target: target
            };
        }
        // Where he is, and his hand to fire from.
        const at = c.start?.by === "feet" ? { x: c.start.x, y: c.start.y } : { x: b.x + b.w / 2, y: b.y + b.h * 0.55 };
        const fire = c.roles?.fire ?? [];
        const role = v < 0.5 ? (fire[Math.min(fire.length - 1, Math.floor(v / 0.5 * fire.length))] ?? c.roles?.shoot ?? "")
            : (c.roles?.fall ?? c.roles?.flip?.[0] ?? "");
        const m = c.metric(role);
        const hand = { x: at.x, y: at.y - m.h * c.scale * 0.9 };
        // Flying 0..0.4, bursting 0.4..0.65, the cobweb growing 0.4..1.
        const fly = Tt.ease(v / 0.4);
        const lines = [], splats = [];
        for (const k of corners) {
            const p = { x: hand.x + (k.x - hand.x) * fly, y: hand.y + (k.y - hand.y) * fly };
            if (v < 0.4) {
                if (c.shot.length > 0)
                    splats.push({ name: c.shot[Math.floor(v / 0.4 * c.shot.length) % c.shot.length], x: p.x, y: p.y, angle: Math.atan2(k.y - hand.y, k.x - hand.x) });
                else
                    lines.push({ from: hand, to: p, alpha: 1 });
            } else if (v < 0.65 && c.burst.length > 0) {
                splats.push({ name: c.burst[Math.min(c.burst.length - 1, Math.floor((v - 0.4) / 0.25 * c.burst.length))], x: k.x, y: k.y });
            }
        }
        // After firing he drops out of sight below the screen.
        const y = v < 0.5 ? at.y : at.y + (c.h + 300 - at.y) * Math.pow((v - 0.5) / 0.5, 1.6);
        return {
            role: v >= 1 ? "" : role, by: "feet", x: at.x, y: y, angle: 0, alpha: 1, face: 1,
            lines: lines, splats: splats, word: null,
            cobwebs: corners.map(k => Object.assign({ t: Tt.ease((v - 0.4) / 0.6) }, k)), target: target
        };
    }
}

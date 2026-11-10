import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// A full-screen panel (the system monitor) falls into place, Spider-Man
// falling just ahead of it. The moment its top comes onto the screen he
// fires a web at each top corner; each bursts where it hits and leaves a
// cobweb sticking the panel to the bar, and he drops out of sight. The panel
// never stops for him. The set's projectile and burst frames when it has
// them, else a plain web line; without him the cobwebs just splat in. Its
// last pose (two cobwebs) is held while the panel is open.
SpriteMove {
    // He's out of sight by then; the cobwebs are grown well before.
    duration: 900

    // When the panel starts falling, and for how long.
    readonly property int fallFrom: 180
    readonly property int fallFor: 420

    function panelDy(c, t) {
        const b = c.body;
        const st = Tt.startTarget(c.start, -(b.y + b.h + 20));
        return st.dy * (1 - Tt.bounce(Tt.ease((t - c.t0 - fallFrom) / fallFor)));
    }

    // When its top comes onto the screen (ms from the start of the move).
    function enters(c) {
        for (let t = 0; t <= fallFrom + fallFor; t += 2)
            if (c.body.y + panelDy(c, c.t0 + t) >= 0)
                return t;
        return fallFrom + fallFor;
    }

    function pose(c, t) {
        const dt = t - c.t0, v = Tt.ease(dt / duration);
        const b = c.body;
        const st = Tt.startTarget(c.start, 0);
        // Reopened while swinging off: it turns back upright as it settles.
        const k = 1 - Tt.ease(dt / 300);
        const target = { dx: st.dx * k, dy: panelDy(c, t), angle: st.angle * k, px: st.px, py: st.py };
        const tE = enters(c);
        const corners = [{ x: b.x, y: b.y, corner: "tl" }, { x: b.x + b.w, y: b.y, corner: "tr" }];
        // The cobwebs grow once the shots land.
        const grow = Tt.ease((dt - tE - (c.figure ? 140 : 0)) / 280);
        const cobwebs = dt < tE ? [] : corners.map(w => Object.assign({ t: grow }, w));
        const pose = {
            role: "", by: "feet", x: b.x + b.w / 2, y: 0, angle: 0, alpha: 1, face: 1,
            lines: [], splats: [], word: null, cobwebs: cobwebs, target: target
        };
        if (!c.figure || v >= 1)
            return pose;
        // Falling from just above the screen to below it, well ahead of the
        // panel (it starts later).
        pose.y = -40 + (c.h + 400) * Math.pow(dt / duration, 1.1);
        const fire = c.roles?.fire ?? [];
        const firing = dt >= tE && dt < tE + 150;
        pose.role = firing ? (fire[Math.min(fire.length - 1, Math.floor((dt - tE) / 150 * fire.length))] ?? c.roles?.shoot ?? "")
            : (c.roles?.fall ?? c.roles?.flip?.[0] ?? "");
        if (dt < tE)
            return pose;
        // From his hand as he fired, flying 140 ms, bursting the next 150.
        const yE = -40 + (c.h + 400) * Math.pow(tE / duration, 1.1);
        const hand = { x: pose.x, y: yE - c.metric(pose.role).h * c.scale * 0.9 };
        const fly = Tt.ease((dt - tE) / 140);
        for (const w of corners) {
            const p = { x: hand.x + (w.x - hand.x) * fly, y: hand.y + (w.y - hand.y) * fly };
            if (fly < 1) {
                if (c.shot.length > 0)
                    pose.splats.push({ name: c.shot[Math.floor(fly * c.shot.length) % c.shot.length], x: p.x, y: p.y, angle: Math.atan2(w.y - hand.y, w.x - hand.x) });
                else
                    pose.lines.push({ from: hand, to: p, alpha: 1 });
            } else if (dt < tE + 290 && c.burst.length > 0) {
                pose.splats.push({ name: c.burst[Math.min(c.burst.length - 1, Math.floor((dt - tE - 140) / 150 * c.burst.length))], x: w.x, y: w.y });
            }
        }
        return pose;
    }
}

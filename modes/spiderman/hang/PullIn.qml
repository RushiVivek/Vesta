import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// The panel comes down on its web and bounces into place. With him, he keeps
// falling, pulling it down with a second web, lets go and drops out of sight
// below the screen. Its last pose is what's held while the panel is open.
SpriteMove {
    duration: 450

    function pose(c, t) {
        const v = Tt.ease((t - c.t0) / duration);
        const from = Tt.startDy(c.start, Tt.hiddenDy(c.rest));
        const target = { dx: 0, dy: from * (1 - Tt.bounce(v)), angle: 0, px: 0, py: 0 };
        const top = Tt.strandEnd(c.rest, target);
        const lines = [{ from: Tt.strandTop(c.rest), to: top, alpha: 1 }];
        let role = "", x = top.x, y = 0;
        if (c.figure && v < 1) {
            // From where he was, on down past the bottom of the screen.
            const y0 = c.start?.by === "feet" ? c.start.y : c.rest.y;
            y = y0 + (c.h + 300 - y0) * Math.pow(v, 1.6);
            role = v < 0.3 ? (c.roles?.fire?.[0] ?? c.roles?.shoot ?? "") : (c.roles?.fall ?? c.roles?.flip?.[0] ?? "");
            const m = c.metric(role);
            // His pull web to the panel's bottom edge, let go at halfway.
            if (v < 0.5)
                lines.push({ from: { x: x, y: y - m.h * c.scale * 0.9 }, to: { x: top.x, y: top.y + c.rest.h }, alpha: 1 - Math.max(0, v - 0.35) / 0.15 });
        }
        return {
            role: role, by: "feet", x: x, y: y, angle: 0, alpha: 1, face: 1,
            lines: lines, splats: [], word: null, target: target
        };
    }
}

import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// A clicked bubble. With him: he pops in at its edge of the screen, webs it
// and yanks it to him and away. Without him: its web stretches, snaps back
// up out of sight, and it flies off its edge of the screen, turning; an
// urgent one's Spider-Man, still clinging, goes with it.
SpriteMove {
    duration: 420

    // He pops in for it (not when already clinging to it: he leaves with it).
    function popper(c) {
        return c.figure && !(c.start && c.start.role);
    }

    function end(c) {
        return c.t0 + (popper(c) ? 560 : duration);
    }

    function pose(c, t) {
        return popper(c) ? yank(c, t) : flick(c, t);
    }

    // The web snapped: its loose end whips back up to the top.
    function whip(c, target, v, at) {
        const top = Tt.strandTop(c.rest), end = Tt.strandEnd(c.rest, target);
        if (v < at)
            return { from: top, to: end, alpha: 1 };
        const back = Math.min(1, (v - at) / 0.2);
        return { from: top, to: { x: end.x + (top.x - end.x) * back, y: end.y * (1 - back) }, alpha: 1 - back };
    }

    // Without him: the web stretches, snaps, and it flies off its own edge.
    function flick(c, t) {
        const v = Tt.ease((t - c.t0) / duration);
        const f = Tt.flick(v, c.side, c.w);
        // Clicked while still arriving: it eases in from where it was.
        const from = Tt.startTarget(c.start, 0);
        const k = 1 - Tt.ease(v / 0.35);
        const target = { dx: f.dx + from.dx * k, dy: f.dy + from.dy * k, angle: f.angle, px: c.rest.w / 2, py: c.rest.h / 2 };
        const line = whip(c, target, v, 0.35);
        const st = c.start;
        const clinging = st && st.role !== "";
        return {
            role: clinging ? st.role : "", by: "hand",
            x: clinging ? st.x + f.dx : 0, y: clinging ? st.y + f.dy : 0,
            angle: clinging ? f.angle : 0, alpha: 1, face: st?.face ?? 1,
            lines: line.alpha > 0 ? [line] : [], splats: [], word: null, target: target
        };
    }

    // With him: he pops in at the bubble's edge of the screen, webs it and
    // yanks it to him and off the screen, jumping back out himself.
    function yank(c, t) {
        const v = Tt.ease((t - c.t0) / 560);
        const out = c.side < 0 ? 1 : -1;
        const edge = out > 0 ? c.w : 0;
        const mid = { x: c.rest.x + c.rest.w / 2, y: c.rest.y + c.rest.h / 2 };
        const handY = mid.y + 40;
        // In from beyond the edge, then back out after the yank.
        const inX = 120 - 190 * Tt.ease(v / 0.2);
        const x = edge + out * (v < 0.45 ? inX : -70 + 230 * Tt.ease((v - 0.45) / 0.4));
        const from = Tt.startTarget(c.start, 0);
        const q = Tt.ease((v - 0.35) / 0.65);
        const gone = edge + out * (c.rest.w / 2 + 80) - mid.x;
        const target = {
            dx: from.dx + (gone - from.dx) * q * q, dy: from.dy + (handY - mid.y - from.dy) * q,
            angle: out * 0.5 * q, px: c.rest.w / 2, py: c.rest.h / 2
        };
        const lines = [];
        const strand = whip(c, target, v, 0.35);
        if (strand.alpha > 0)
            lines.push(strand);
        const hand = { x: x, y: handY };
        const at = { x: mid.x + target.dx, y: mid.y + target.dy };
        if (v >= 0.2 && v < 0.9) {
            const shoot = Tt.ease((v - 0.2) / 0.15);
            lines.push({ from: hand, to: { x: hand.x + (at.x - hand.x) * shoot, y: hand.y + (at.y - hand.y) * shoot }, alpha: 1 });
        }
        return {
            role: v >= 1 ? "" : (c.roles?.shoot ?? c.roles?.fire?.[0] ?? ""), by: "hand", x: x, y: handY,
            angle: 0, alpha: 1, face: -out,
            lines: lines, splats: [], word: null, target: target
        };
    }
}

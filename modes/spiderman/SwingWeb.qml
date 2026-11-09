import QtQuick
import qs.core

// The web: a braided line from the wrist to a cone of strands stuck to the
// seam. Drawn in ink like the rest of the mode: white strands over a black
// outline. Repainted every frame while the swing moves.
Canvas {
    id: canvas

    // The Swing whose state this draws.
    property Item swing: null

    renderStrategy: Canvas.Cooperative
    visible: swing !== null && swing.shot > 0 && swing.fade < 1

    readonly property color white: "#f2f2f2"
    readonly property color ink: Theme.ink

    Connections {
        target: canvas.swing
        function onShotChanged() { canvas.requestPaint(); }
        function onStickChanged() { canvas.requestPaint(); }
        function onTautChanged() { canvas.requestPaint(); }
        function onSlideChanged() { canvas.requestPaint(); }
        function onLooseChanged() { canvas.requestPaint(); }
        function onFadeChanged() { canvas.requestPaint(); }
        function onNozzleChanged() { canvas.requestPaint(); }
    }

    // The same "random" every frame, so the fibres don't flicker.
    function rnd(i) {
        const s = Math.sin(i * 127.1 + 311.7) * 43758.5453;
        return s - Math.floor(s);
    }

    function rgba(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    // A polyline from points [[x, y], …].
    function trace(ctx, pts) {
        ctx.beginPath();
        pts.forEach((p, i) => i === 0 ? ctx.moveTo(p[0], p[1]) : ctx.lineTo(p[0], p[1]));
    }

    // Ink first, a bit wider, then the white strand on top.
    function inked(ctx, pts, width, alpha, outline) {
        trace(ctx, pts);
        ctx.strokeStyle = rgba(ink, alpha);
        ctx.lineWidth = width + outline;
        ctx.stroke();
        ctx.strokeStyle = rgba(white, alpha);
        ctx.lineWidth = width;
        ctx.stroke();
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const o = swing;
        if (!o)
            return;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        const ax = o.edgeX, ay = o.hookNowY;
        const nz = o.nozzle;
        // The cone's tip sits back along the line from the hook.
        const lx = ax - nz.x, ly = ay - nz.y;
        const ll = Math.max(1, Math.hypot(lx, ly));
        const coneLen = 70 * o.stick;
        const apexX = ax - lx / ll * coneLen, apexY = ay - ly / ll * coneLen;

        // ── the line: nozzle -> cone tip; shortens to the tip once let go ──
        const tipX = nz.x + (apexX - nz.x) * o.shot;
        const tipY = nz.y + (apexY - nz.y) * o.shot;
        const fromX = nz.x + (tipX - nz.x) * o.loose;
        const fromY = nz.y + (tipY - nz.y) * o.loose;
        const dx = tipX - fromX, dy = tipY - fromY;
        const len = Math.hypot(dx, dy);
        if (len > 2 && o.loose < 1) {
            const nx = -dy / len, ny = dx / len;
            // Slack sags; taut or moving, it's straight. Letting go whips it.
            const sag = 26 * (1 - o.taut) * (1 - Math.min(1, o.slide * 3)) * (1 - o.shot * 0.4)
                      + 30 * Math.sin(o.loose * Math.PI);
            const at = t => {
                const b = 4 * t * (1 - t) * sag;
                return [fromX + dx * t + nx * b, fromY + dy * t + ny * b];
            };
            const n = Math.max(8, Math.floor(len / 5));
            const twist = len / 38;
            const alpha = 1 - o.loose;
            const amp = 2.6 - 0.6 * o.taut;
            const centre = [];
            for (let i = 0; i <= n; i++)
                centre.push(at(i / n));

            // Loose fibres and the odd bead of web fluid, under the line.
            const step = 11;
            for (let s = step, i = 0; s < len - 6; s += step, i++) {
                const t = s / len, p = at(t);
                const side = rnd(i) > 0.5 ? 1 : -1;
                const l = 4 + rnd(i + 7) * 9;
                const back = 0.3 + rnd(i + 3) * 0.6;
                inked(ctx, [p, [p[0] - dx / len * l * back + nx * side * l, p[1] - dy / len * l * back + ny * side * l]], 1.1, 0.8 * alpha, 1.6);
            }

            // The ink tube the braid sits in.
            trace(ctx, centre);
            ctx.strokeStyle = rgba(ink, alpha);
            ctx.lineWidth = 2 * amp + 5;
            ctx.stroke();

            // Three strands twisted round each other.
            for (let k = 0; k < 3; k++) {
                const pts = [];
                for (let i = 0; i <= n; i++) {
                    const t = i / n;
                    const p = centre[i];
                    const w = Math.sin(t * twist * Math.PI * 2 + k * 2.094) * amp;
                    pts.push([p[0] + nx * w, p[1] + ny * w]);
                }
                trace(ctx, pts);
                ctx.strokeStyle = rgba(white, (k === 0 ? 1 : 0.8) * alpha);
                ctx.lineWidth = k === 0 ? 1.9 : 1.4;
                ctx.stroke();
            }
            for (let s = step * 2, i = 0; s < len - 6; s += step * 2, i++) {
                if (rnd(i + 11) > 0.6) {
                    const p = at(s / len);
                    ctx.fillStyle = rgba(ink, alpha);
                    ctx.beginPath();
                    ctx.arc(p[0], p[1], 3, 0, Math.PI * 2);
                    ctx.fill();
                    ctx.fillStyle = rgba(white, alpha);
                    ctx.beginPath();
                    ctx.arc(p[0], p[1], 1.9, 0, Math.PI * 2);
                    ctx.fill();
                }
            }
        }

        // ── the cone: the line splays into strands stuck along the seam ──
        if (o.stick > 0) {
            const alpha = 1 - o.fade;
            const n = 11, spread = 52 * o.stick;
            const feet = [];
            for (let i = 0; i < n; i++) {
                const t = i / (n - 1) - 0.5;
                feet.push([ax + (rnd(i + 40) - 0.5) * 18, ay + t * 2 * spread + (rnd(i + 60) - 0.5) * 8]);
            }
            // Strands bow slightly outward from the tip.
            const strand = (f, k) => {
                const bx = feet[k][0], by = feet[k][1];
                const mx = (apexX + bx) / 2, my = (apexY + by) / 2;
                const cx = mx + (my - ay) * 0.08, cy = my + (by - ay) * 0.12;
                const u = 1 - f;
                return [u * u * apexX + 2 * u * f * cx + f * f * bx, u * u * apexY + 2 * u * f * cy + f * f * by];
            };
            const strands = [];
            for (let k = 0; k < n; k++) {
                const pts = [];
                for (let s = 0; s <= 12; s++)
                    pts.push(strand(s / 12, k));
                strands.push(pts);
            }
            // Cross threads between neighbouring strands, sagging toward the tip.
            const threads = [0.35, 0.6, 0.82].map(f => {
                const pts = [];
                for (let k = 0; k < n; k++)
                    pts.push(strand(f, k));
                return pts;
            });
            // All the ink first, so no outline crosses a white strand.
            ctx.strokeStyle = rgba(ink, alpha);
            ctx.lineWidth = 3.4;
            strands.forEach(pts => { trace(ctx, pts); ctx.stroke(); });
            ctx.lineWidth = 2.6;
            threads.forEach(pts => { trace(ctx, pts); ctx.stroke(); });
            ctx.strokeStyle = rgba(white, alpha);
            ctx.lineWidth = 1.3;
            strands.forEach(pts => { trace(ctx, pts); ctx.stroke(); });
            ctx.lineWidth = 0.9;
            threads.forEach(pts => { trace(ctx, pts); ctx.stroke(); });
            // A blob where each strand sticks, and one at the tip.
            const blob = (x, y, r) => {
                ctx.fillStyle = rgba(ink, alpha);
                ctx.beginPath();
                ctx.arc(x, y, r + 1.2, 0, Math.PI * 2);
                ctx.fill();
                ctx.fillStyle = rgba(white, alpha);
                ctx.beginPath();
                ctx.arc(x, y, r, 0, Math.PI * 2);
                ctx.fill();
            };
            feet.forEach(f => blob(f[0], f[1], 1.8));
            blob(apexX, apexY, 2.8 * o.stick);
        }
    }
}

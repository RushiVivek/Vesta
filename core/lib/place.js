.pragma library

// Where a panel sits inside a full-screen layer. Panels that draw outside
// their own box (a mode's webs, a figure) live in a layer covering the whole
// output and take clicks only on the panel (an input mask); this puts the
// panel where the layer shell would have put a window of its size, so it
// looks the same as before in every mode.
//
// spec: { top, bottom, left, right (anchored edges), mt, mb, ml, mr
// (margins), w, h (size; 0 with both edges of an axis = stretch) }.
// Anchored to one edge of an axis: that margin from it. To both or neither:
// centred (both and no size: stretched between the margins).
function rect(screenW, screenH, spec) {
    const s = spec || {};
    const axis = (len, a, b, ma, mb, size) => {
        ma = ma || 0;
        mb = mb || 0;
        if (a && b && !size)
            return { pos: ma, size: len - ma - mb };
        if (a && !b)
            return { pos: ma, size: size };
        if (b && !a)
            return { pos: len - mb - size, size: size };
        return { pos: Math.round((len - size) / 2), size: size };
    };
    const x = axis(screenW, s.left, s.right, s.ml, s.mr, s.w || 0);
    const y = axis(screenH, s.top, s.bottom, s.mt, s.mb, s.h || 0);
    return { x: x.pos, y: y.pos, w: x.size, h: y.size };
}

// The screen minus the bar (barSide "top" or "bottom", barH 0 = no bar).
function underBar(screenW, screenH, barSide, barH) {
    const h = barH || 0;
    return { x: 0, y: barSide === "bottom" ? 0 : h, w: screenW, h: screenH - h };
}

// The screen minus what other surfaces reserve (Hyprland's monitor
// `reserved`: [left, top, right, bottom]; the bar, a docked phone), where
// a window that didn't ignore them would have been laid out.
function usable(screenW, screenH, reserved) {
    const r = reserved || [0, 0, 0, 0];
    const l = r[0] || 0, t = r[1] || 0, rr = r[2] || 0, b = r[3] || 0;
    return { x: l, y: t, w: screenW - l - rr, h: screenH - t - b };
}

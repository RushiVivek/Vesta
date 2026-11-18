.pragma library

// When the visitor may drop in (docs/components/visitor.md, "When he never
// comes"). `s`: { hasVisitor, hasHang, reduceMotion, chance, busy, idle,
// fullscreen, switching }.
function canVisit(s) {
    return !!s.hasVisitor && !!s.hasHang && !s.reduceMotion && s.chance > 0
        && !s.busy && !s.idle && !s.fullscreen && !s.switching;
}

// Settings.visitChance kept to 0..0.5 (a hand edit could say anything);
// not a number: the default.
function chanceOf(v) {
    const n = Number(v);
    if (v === undefined || v === null || v === "" || isNaN(n))
        return 0.1;
    return Math.max(0, Math.min(0.5, n));
}

// The screen named like the focused monitor, or "" when none is.
function screenFor(screens, focused) {
    return screens.indexOf(focused) !== -1 ? focused : "";
}

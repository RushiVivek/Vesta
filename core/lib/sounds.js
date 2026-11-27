.pragma library

// Whether and how a mode sound plays (core/Sounds.qml). Pure, for tests.

// A volume setting as 0..1: junk from settings.json reads as the default.
function volume(v) {
    const n = Number(v);
    if (v === undefined || v === null || v === "" || isNaN(n))
        return 0.5;
    return Math.min(1, Math.max(0, n));
}

// The command that plays o.file, or [] when it should stay silent: no file,
// sounds off, the output muted, volume 0, or within o.cooldownMs of the
// last sound (o.last, o.now in ms, wall clock).
function command(o) {
    const v = volume(o.volume);
    if (!o.file || !o.enabled || o.muted || v === 0)
        return [];
    // A clock that stepped back (o.now < o.last) ends the cooldown.
    if (o.now >= o.last && o.now - o.last < o.cooldownMs)
        return [];
    return ["pw-play", "--volume=" + v, o.file];
}

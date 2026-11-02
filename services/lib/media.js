.pragma library

// Pure helpers for the Media service: which player to show, and how far
// through the track it is.

// The index of the player to show: the one the user picked (by D-Bus name)
// while it's still open, else the first one playing, else the first one.
// -1 when there are no players.
function pick(players, picked) {
    if (players.length === 0)
        return -1;
    const mine = picked !== "" ? players.findIndex(p => p.dbusName === picked) : -1;
    if (mine !== -1)
        return mine;
    const playing = players.findIndex(p => p.isPlaying);
    return playing !== -1 ? playing : 0;
}

// How far through the track, 0..1. Streams and players without a length
// report 0 or junk, which reads as the start.
function progress(position, length) {
    if (!isFinite(position) || !isFinite(length) || length <= 0)
        return 0;
    return Math.max(0, Math.min(1, position / length));
}

// "1:24", or "1:02:05" from an hour up.
function clock(seconds) {
    const s = isFinite(seconds) && seconds > 0 ? Math.floor(seconds) : 0;
    const h = Math.floor(s / 3600);
    const m = Math.floor(s / 60) % 60;
    const ss = String(s % 60).padStart(2, "0");
    return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + ss : m + ":" + ss;
}

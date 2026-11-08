.pragma library

// Where an arrow key lands, for the controls that take the keyboard
// (tests/tst_keynav.qml). Arrows stop at the ends; Tab is what wraps.

// The index `dir` (+1 or -1) away from `index` among `count` items, kept
// inside the list. -1 (nothing highlighted) starts at the end `dir` points
// away from; past the end (the list shrank) comes back to the last item.
// -1 when the list is empty.
function step(count, index, dir) {
    if (count <= 0)
        return -1;
    if (index < 0)
        return dir > 0 ? 0 : count - 1;
    if (index >= count)
        return count - 1;
    return Math.max(0, Math.min(count - 1, index + dir));
}

// The id of the option next to `currentId` in `model` ([{ id }]).
function neighbour(model, currentId, dir) {
    const i = model.findIndex(o => o.id === currentId);
    const j = step(model.length, i, dir);
    return j < 0 ? "" : model[j].id;
}

// A 0–1 level moved 5 % (a volume slider), on whole percents.
function level(value, dir) {
    const pct = Math.round(value * 100) + dir * 5;
    return Math.max(0, Math.min(100, pct)) / 100;
}

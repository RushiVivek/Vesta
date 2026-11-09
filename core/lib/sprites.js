.pragma library

// Rules for the sprite engine (core/Sprite*.qml): figures drawn from frames
// a mode's build step put under the data folder (see docs/core.md).

// The pack and skin to draw: the ones the settings name when the index
// lists them, else the first pack / that pack's first skin. null when there
// is nothing to draw.
function pickFigure(index, figure, skin) {
    const packs = index && Array.isArray(index.packs) ? index.packs : [];
    const pack = packs.find(p => p.id === figure) || packs[0];
    if (!pack || !Array.isArray(pack.skins) || pack.skins.length === 0)
        return null;
    const s = pack.skins.find(k => k.id === skin) || pack.skins[0];
    return { pack: pack.id, skin: s.id };
}

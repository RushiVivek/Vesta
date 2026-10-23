.pragma library

// Brightness 0..1 from one line of `brightnessctl -m`
// ("device,class,current,percent,max"), or -1 if it can't be read.
function brightness(line) {
    const parts = String(line).trim().split(",");
    // brightnessctl can fall back to an LED (Caps Lock, LAN) on machines
    // without a backlight; that's no screen brightness.
    if (parts.length < 5 || parts[1] !== "backlight")
        return -1;
    const current = Number(parts[2]);
    const max = Number(parts[4]);
    if (!isFinite(current) || !isFinite(max) || max <= 0)
        return -1;
    return current / max;
}

// Caps/Num Lock from `hyprctl devices -j`. The main keyboard's state is the
// real one; without a main keyboard, a lock counts as on if any keyboard
// reports it.
function locks(json) {
    let keyboards = [];
    try {
        keyboards = JSON.parse(json).keyboards ?? [];
    } catch (e) {
        keyboards = [];
    }
    const main = keyboards.find(k => k.main);
    const from = main ? [main] : keyboards;
    return {
        capsLock: from.some(k => k.capsLock === true),
        numLock: from.some(k => k.numLock === true)
    };
}

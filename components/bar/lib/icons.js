.pragma library

// Nerd Font glyphs for the bar's indicators, picked by level.
// Code points are from the Material Design set in Nerd Fonts (nf-md-*).

var g = String.fromCodePoint;

function volume(level, muted) {
    if (muted || level <= 0)
        return g(0xF075F);              // volume_off
    if (level < 0.34)
        return g(0xF057F);              // volume_low
    if (level < 0.67)
        return g(0xF0580);              // volume_medium
    return g(0xF057E);                  // volume_high
}

function network(kind, strength) {
    if (kind === "wired")
        return g(0xF0200);              // ethernet
    if (kind !== "wifi")
        return g(0xF092D);              // wifi_strength_off
    if (strength >= 80)
        return g(0xF0928);              // wifi_strength_4
    if (strength >= 60)
        return g(0xF0925);              // wifi_strength_3
    if (strength >= 40)
        return g(0xF0922);              // wifi_strength_2
    return g(0xF091F);                  // wifi_strength_1
}

function battery(percent, charging) {
    if (charging)
        return g(0xF0084);              // battery_charging
    const tens = Math.max(1, Math.round(percent / 10));
    if (tens >= 10)
        return g(0xF0079);              // battery (full)
    return g(0xF007A + tens - 1);       // battery_10 .. battery_90 are consecutive
}

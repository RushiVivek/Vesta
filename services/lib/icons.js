.pragma library

// Nerd Font glyphs for indicators and popups, picked by level or state.
// Shared by the bar and the OSD.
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

// Bluetooth off, on, or on with a device connected.
function bluetooth(on, connected) {
    if (!on)
        return g(0xF00B2);              // bluetooth_off
    return connected ? g(0xF00B1) : g(0xF00AF); // bluetooth_connect : bluetooth
}

function battery(percent, charging) {
    if (charging)
        return g(0xF0084);              // battery_charging
    const tens = Math.max(1, Math.round(percent / 10));
    if (tens >= 10)
        return g(0xF0079);              // battery (full)
    return g(0xF007A + tens - 1);       // battery_10 .. battery_90 are consecutive
}

function brightness(level) {
    return g(level < 0.5 ? 0xF00DF : 0xF00E0); // brightness_5 : brightness_7
}

function mic(muted) {
    return g(muted ? 0xF036D : 0xF036C);    // microphone_off : microphone
}

// The button just pressed; for play/pause, the state it led to.
function media(action, playing) {
    switch (action) {
    case "next":
        return g(0xF04AD);                  // skip_next
    case "previous":
        return g(0xF04AE);                  // skip_previous
    case "stop":
        return g(0xF04DB);                  // stop
    default:
        return g(playing ? 0xF03E4 : 0xF040A); // pause : play
    }
}

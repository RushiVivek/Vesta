.pragma library

// Everything the repo can provide. installed.json (written by install.sh)
// picks a subset; when it's absent (running from the repo) everything loads.
var ALL_COMPONENTS = ["bar", "notifications", "osd", "quicksettings", "idle", "settings", "wallpaper", "overview", "hotcorners", "power", "launcher", "sysmon", "phone", "specials", "visitor"];
var ALL_MODES = ["normal", "debug", "spiderman"];

// `wanted` comes from installed.json, so it may hold names from an older or
// newer checkout: unknown names are dropped rather than trusted. `required`
// entries are always kept because other code depends on them (Normal is the
// fallback for every mode).
function select(all, wanted, required) {
    // Anything but a list (missing key, hand-edit gone wrong) counts as
    // "not specified"; a string would otherwise match by substring.
    if (!Array.isArray(wanted))
        return all.slice();
    return all.filter(name => wanted.indexOf(name) !== -1 || required.indexOf(name) !== -1);
}

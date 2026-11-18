.pragma library
.import "lead.js" as L

// Frames around application windows, drawn by the imgborders Hyprland
// plugin from a PNG (ModeDef.windowFrames). A mode lists its frames, the
// first being its default; Settings.modeFrames holds the user's pick per
// mode ("none" = off). The pick becomes Lua appended to the mode's own
// (core/Hypr.qml), so leaving the mode's reload clears it like the rest.

// The frame to use: null for "none" or a mode without frames; the first
// frame when nothing (or a frame the mode no longer has) was picked.
function chosen(frames, id) {
    if (!frames || frames.length === 0 || id === "none")
        return null;
    return frames.find(f => f.id === id) ?? frames[0];
}

// The id the Settings row shows as picked.
function choiceId(frames, id) {
    return chosen(frames, id)?.id ?? "none";
}

// Lua for the plugin, run only when it's loaded: without it Hyprland
// rejects plugin:imgborders settings, and the mode's own borders stay.
// The art is drawn for scale 1, smoothed, unblurred, so those are set too:
// the user's own imgborders settings would otherwise apply to it. It runs
// under pcall, so a failing frame can't stop the Lua after it (the lead).
function lua(frame) {
    if (!frame)
        return "";
    const set = "hl.config({ plugin = { imgborders = { image = " + L.luaString(frame.image)
        + ", sizes = " + frame.sizes + ", insets = " + (frame.insets ?? 0)
        + ", scale = 1, smooth = true, blur = false } } })";
    return 'do local ok, err = pcall(function() for _, p in ipairs(hl.get_loaded_plugins()) do if p.name == "imgborders" then '
        + set + ' end end end)\nif not ok then print("vesta frame: " .. tostring(err)) end end';
}

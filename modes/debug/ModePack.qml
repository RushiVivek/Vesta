import QtQuick
import qs.core

// Test-only mode: loud colours and slow workspace animations so a switch is
// obvious. Defines no choreographies, which proves the fallback to Normal.
ModeDef {
    name: "debug"
    displayName: "Debug"
    colors: ({
        base: "#eff1f5", surface: "#ccd0da", overlay: "#bcc0cc",
        text: "#4c4f69", subtext: "#6c6f85",
        accent: "#ff0000", onAccent: "#ffffff", urgent: "#d20f39"
    })
    hyprLua: 'hl.animation({ leaf = "workspaces", enabled = true, speed = 15, bezier = "default" })'
}

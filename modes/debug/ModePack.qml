import QtQuick
import qs.core

// Test-only mode: a loud accent and slow workspace animations so a switch is
// obvious. Defines no choreographies, which proves the fallback to Normal.
ModeDef {
    name: "debug"
    displayName: "Debug"
    // Dark like everything else by default; the red accent is what makes a
    // switch obvious.
    colors: ({
        base: "#181825", surface: "#313244", overlay: "#45475a",
        text: "#cdd6f4", subtext: "#a6adc8",
        accent: "#ff0000", onAccent: "#ffffff", urgent: "#f38ba8"
    })
    hyprLua: 'hl.animation({ leaf = "workspaces", enabled = true, speed = 15, bezier = "default" })'
}

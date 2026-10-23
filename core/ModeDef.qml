import QtQuick

// What a mode pack provides. Every modes/<name>/ModePack.qml is one of these.
// Leave a property unset (undefined) to use Normal's; `null` / "" mean
// "deliberately nothing" (see core/lib/modes.js).
QtObject {
    property string name
    property string displayName

    // A palette object with the roles in core/lib/palette.js, or null to use
    // Normal's palette (wallpaper or preset).
    property var colors: undefined

    // kind ("bar", "panel", "popup", ...) -> Component whose root is a
    // Choreography. Kinds left out fall back to Normal's.
    property var choreographies: undefined

    // Lua run through `hyprctl eval` while this mode is active, on top of
    // the user's own Hyprland config. "" = the user's config untouched.
    property string hyprLua: ""

    // Darwan lockscreen theme to switch to; "" = leave Darwan alone.
    property string lockTheme: ""
}

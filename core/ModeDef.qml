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

    // kind -> Component whose root is a Choreography. Kinds left out fall
    // back to Normal's. Kinds: bar, panel (small panels and menus), window
    // (Settings: big, centred), switcher (Alt+Tab), picker (the wallpaper
    // picker), popup (a notification), osd, overview, power, spotlight,
    // appgrid, sysmon, phone.
    property var choreographies: undefined

    // How surfaces are drawn: role (core/lib/modes.js FRAME_ROLES) ->
    // Component whose root is a Frame. Roles left out fall back to Normal's;
    // null draws nothing behind the content.
    property var frames: undefined

    // Shape tokens: { corners (how round corners are: 1 as drawn, 0
    // square; see Theme.corner), titleFont,
    // titleWeight, titleScale (title sizes are multiplied by it, for
    // lettering that runs small), bodyFont (all other Vesta text),
    // bodyScale (its sizes are multiplied by it; see Theme.body),
    // fillScreen (full-screen views such as the system monitor fill the
    // screen under the bar instead of an inset panel), hangGap (px between
    // the bar and the panels that open from it) }. Each key left out falls
    // back to Normal's.
    property var style: undefined

    // How long (ms) windows stay mapped after closing, so the longest exit
    // of the mode's choreographies can play (see Linger).
    property var lingerMs: undefined

    // Leading workspace switches: { overlay, curve, ms }. While set, the
    // user's workspace binds go through the shell (core/lead.lua), which
    // plays `overlay` (a Component whose root is a SwitchOverlay) before it
    // dispatches, and Hyprland slides workspaces on `curve`
    // ([x1, y1, x2, y2]) over `ms`, the same as the overlay. null = the
    // user's binds and animation untouched.
    property var workspaceSwitch: undefined

    // Visits (components/visitor): a list of SpriteMove Components played
    // in order when the figure drops in now and then. null = no visitor.
    property var visitor: undefined

    // The power screen's view, instead of the ring: a Component whose root
    // takes `selected`, `holding`, `progress`, `shown`, `ran` and `holdBy`,
    // emits hovered(index), pressed(index) and released, and says with
    // `fullScreen` whether it covers the window (see components/power).
    property var powerView: undefined

    // The overview focus view's layout, instead of the strip: a Component
    // whose root keeps Strip's contract (components/overview/Strip.qml):
    // takes control, drag, pictures, cards, wallpaper, slide and showing;
    // gives axis, layoutKey, cardItem, tileItem, cardAt and gapAt.
    property var overviewView: undefined

    // Sprite figures the mode's animations draw (the switch, panels,
    // popups): a folder under Paths.dataDir with an index.json, built from
    // the user's own files. Settings -> Look then offers a figure, skin, size
    // and how often he shows up on panels (Settings.switch*, figureChance).
    // "" = none.
    property var figures: undefined

    // Lua run through `hyprctl eval` while this mode is active, on top of
    // the user's own Hyprland config. "" = the user's config untouched.
    property string hyprLua: ""

    // Frames around application windows, drawn by the imgborders Hyprland
    // plugin (core/lib/windowframe.js): [{ id, name, image, sizes, insets }],
    // image an absolute PNG path, sizes its slice size in px, insets how far
    // the image sits under the window (default 0). The first is the
    // default; Settings.modeFrames holds the pick. [] = no frames.
    property var windowFrames: []

    // Named sounds: name -> file name in Paths.dataDir/sounds/<mode>/
    // (core/Sounds.qml plays them). The files stay out of the repo.
    // Normal has none.
    property var sounds: undefined

    // Darwan lockscreen theme to switch to; "" = leave Darwan alone.
    property string lockTheme: ""
    // `darwan set` key → value pairs applied with lockTheme (e.g. the
    // theme's options); re-applied when they change while the mode is on.
    property var lockSettings: ({})

    // What the mode changes outside Vesta (services/ModeLook.qml). Each is
    // undefined = Normal's, null = none.
    // Absolute path to a `matugen json` colour file for the apps (kitty,
    // GTK, ...); null = colours come from the wallpaper.
    property var matugen: undefined
    // The mode's wallpaper profile in the picker:
    // { name, folder (may start with ~), first (file opened the first time) }.
    property var wallpapers: undefined
    // Cursor theme while the mode is on: { theme, size }; without a size,
    // the user's (XCURSOR_SIZE).
    property var cursor: undefined
}

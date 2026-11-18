import QtQuick
import qs.core

// A normal little desktop. Also the fallback for anything another mode
// leaves out, so it must define every choreography kind.
ModeDef {
    name: "normal"
    displayName: "Normal"
    colors: null
    hyprLua: ""
    // The user picks it (settings.json), since any Darwan theme suits Normal.
    lockTheme: Settings.normalLockTheme
    // App colours from the wallpaper, the user's own wallpapers and cursor.
    matugen: null
    wallpapers: null
    cursor: null
    // Workspace switches are the user's own binds and animation.
    workspaceSwitch: null
    // No visits.
    visitor: null
    figures: ""

    readonly property Component fadeSlide: Component { FadeSlide {} }
    // Notifications drop in from the top edge, the OSD rises from below:
    // a longer, softer move, so a popup that wasn't asked for doesn't snap.
    readonly property Component drop: Component { FadeSlide { offset: -24; inDuration: 260; outDuration: 180 } }
    readonly property Component rise: Component { FadeSlide { offset: 16; inDuration: 200; outDuration: 160 } }
    // The overview zooms out of the desktop into its card and back.
    readonly property Component zoom: Component { Zoom {} }
    // The phone lifts up into view, like taking it out of a pocket.
    readonly property Component lift: Component { FadeSlide { offset: 40; inDuration: 240; outDuration: 180 } }
    // Every surface draws what its component asks for (its hints); headings
    // are plain text.
    readonly property Component plain: Component { Plain {} }
    frames: ({ bar: plain, panel: plain, bubble: plain, osd: plain, pill: plain, title: null, card: plain, button: plain, scrim: plain, device: plain, control: plain, track: plain, knob: plain, caption: null, tile: plain, badge: plain, tag: null, strip: null, key: plain })
    // Exits here are short; Linger keeps windows mapped this long.
    lingerMs: 300

    style: ({ corners: 1, titleFont: "Inter", titleWeight: Font.DemiBold, titleScale: 1, bodyFont: "Inter", bodyScale: 1, homeGlyph: 0xF0766,
        // Full-screen views keep their inset panel; panels sit right at the bar.
        fillScreen: false, hangGap: 0,
        // The phone's home screen: the long date under the time, no AM/PM.
        phone: { dateFormat: "dddd, d MMMM", dateInline: false, meridiem: false } })

    choreographies: ({ bar: fadeSlide, panel: fadeSlide, window: fadeSlide, switcher: fadeSlide, picker: fadeSlide, popup: drop, osd: rise, overview: zoom, power: fadeSlide, spotlight: fadeSlide, appgrid: fadeSlide, sysmon: fadeSlide, phone: lift })
}

import QtQuick
import qs.core
import "hang"
import "entrance"
import "visit" as Visit

// Spider-Man, comic first: flat red and blue, black ink, a yellow pop.
// Round 1: colours, the app palette, wallpapers, the cursor and borders.
// Round 2: every surface drawn as a comic panel (frames, style).
// Round 3: the web swing between workspaces (Swing).
// Round 4: panels and popups hang off webs (hang/).
// Round 5: the skyline overview. Round 6: comic frames around windows.
ModeDef {
    id: root
    name: "spiderman"
    displayName: "Spider-Man"
    // Darwan's spider-man theme (Pixel Night City with Spidey hanging from
    // the top edge), in the suit of the Cosmic figure picked in Settings →
    // Look; another figure (Luka) leaves the theme's suit alone.
    lockTheme: "spider-man"
    lockSettings: (Settings.switchFigure || "cosmic") === "cosmic" ? { "spider-man.suit": Settings.switchSkin || "default" } : ({})

    colors: ({
        base: "#0f1a33", surface: "#1c3f94", overlay: "#2a4fae",
        text: "#f2f2f2", subtext: "#c9cfdf",
        accent: "#c8102e", onAccent: "#ffffff", urgent: "#ff5a3c",
        ink: "#0b0b0f", highlight: "#ffd23f"
    })

    // A calmer navy version for the apps, which you work in all day. A plain
    // path: matugen is run as a program and doesn't take file:// URLs.
    matugen: decodeURIComponent(Qt.resolvedUrl("matugen.json").toString().replace(/^file:\/\//, ""))

    // Copyrighted art stays out of the repo: the folder is the user's.
    wallpapers: ({ name: "Spider-Man", folder: "~/Pictures/vesta-modes/spider-man", first: "wallhaven-21z7w6.jpg" })

    // Original art, built in cursor/ and installed by install.sh. No size:
    // it keeps the user's cursor size.
    cursor: ({ theme: "vesta-spider" })

    // Thick inked borders with square comic-panel corners. Applied with
    // `hyprctl eval`; leaving the mode reloads the user's own config.
    hyprLua: 'hl.config({ general = { border_size = 3, ["col.active_border"] = "0xffc8102e", ["col.inactive_border"] = "0xff0b0b0f" }, decoration = { rounding = 0 } })'

    // Comic frames around the windows, outside those borders (the red line
    // still shows which window has focus). Drawn by the imgborders plugin;
    // original art from art/frames/frames.py (sizes and insets as drawn
    // there). Brush's long slices let its stroke swell slowly; most of each
    // sits under the window, so it still sticks out only 14 px.
    windowFrames: [
        { id: "ink", name: "Ink panel", image: root.path("art/frames/ink.png"), sizes: 16 },
        { id: "brush", name: "Brush", image: root.path("art/frames/brush.png"), sizes: 48, insets: 34 }
    ]
    // A plain path to one of the mode's files: the plugin and matugen are
    // separate programs and don't take file:// URLs.
    function path(rel) {
        return decodeURIComponent(Qt.resolvedUrl(rel).toString().replace(/^file:\/\//, ""));
    }

    // Comic lettering for headings and the clock (SIL OFL, fonts/OFL.txt).
    readonly property FontLoader bangers: FontLoader {
        source: Qt.resolvedUrl("fonts/Bangers-Regular.ttf")
    }
    // Vesta's own text: Comic Neue, a comic hand that still reads small
    // (SIL OFL, fonts/OFL-ComicNeue.txt). Regular and Bold, so bold text
    // stays the same family.
    readonly property FontLoader comicNeue: FontLoader {
        source: Qt.resolvedUrl("fonts/ComicNeue-Regular.ttf")
    }
    readonly property FontLoader comicNeueBold: FontLoader {
        source: Qt.resolvedUrl("fonts/ComicNeue-Bold.ttf")
    }
    // Panels hang off webs (hang/). Their exits are long (a panel swinging
    // off), so windows stay up a while after closing.
    readonly property Component hang: Component { Hang {} }
    // Things that come back again and again: the strand alone, no Spidey.
    readonly property Component strand: Component { Hang { allowFigure: false } }
    // Settings on two webs; the system monitor stuck up with cobwebs.
    readonly property Component pinned: Component { Pinned {} }
    readonly property Component cobwebbed: Component { Cobwebbed {} }
    // Notification bubbles shot down on webs, flicked off when clicked.
    readonly property Component bubbleWeb: Component { BubbleWeb {} }
    // The power menu is the screen itself, broken (Shatter). It animates
    // itself, so the surface only stays up while its exit plays (Stay).
    readonly property Component shatter: Component { Shatter {} }
    readonly property Component stay: Component { Stay { holdMs: 820 } }
    powerView: shatter
    // The overview's focus view is a dusk skyline, a building per workspace
    // (Skyline). Made from its file rather than inline: it uses the overview
    // component's cards, so the pack still loads where that isn't installed.
    overviewView: Qt.createComponent(Qt.resolvedUrl("Skyline.qml"))
    // The app grid, the wallpaper picker and the centre phone arrive on a
    // web (entrance/).
    readonly property Component splash: Component { Splash {} }
    readonly property Component netIn: Component { NetIn {} }
    readonly property Component phoneYank: Component { PhoneYank {} }
    choreographies: ({ appgrid: splash, picker: netIn, phone: phoneYank, panel: hang, spotlight: hang, osd: strand, switcher: strand, window: pinned, sysmon: cobwebbed, popup: bubbleWeb, power: stay })
    lingerMs: 1200
    // The thwip when a web fires (the keyboard swing, the picker and phone
    // entrances). The clip isn't in the repo: put it at
    // Paths.dataDir/sounds/spiderman/.
    sounds: ({ thwip: "thwip.ogg" })

    style: ({
        corners: 0, // square comic panels
        // Room under the bar for the web holding a panel up; the system
        // monitor fills the screen, stuck to the bar.
        hangGap: 24, fillScreen: true,
        titleFont: bangers.status === FontLoader.Ready ? bangers.name : "Bangers",
        titleWeight: Font.Normal,
        // Narrow capitals: a size up to read like the body font.
        titleScale: 1.45,
        bodyFont: comicNeue.status === FontLoader.Ready ? comicNeue.name : "Comic Neue",
        // Comic Neue runs small and thin next to Inter: a size up.
        bodyScale: 1.15,
        // The phone's Home key: a spider (Material Design Icons "spider").
        homeGlyph: 0xF11EA,
        // The bar's Vesta button: Spider-Man's face on a red disc, in the
        // classic colours (original drawing; layers in a 24 x 24 box).
        vestaIcon: [
            { fill: "#0b0b0f", path: "M12 0.5A11.5 11.5 0 1 0 12 23.5A11.5 11.5 0 1 0 12 0.5Z" },
            { fill: "#e01b24", path: "M12 1.9A10.1 10.1 0 1 0 12 22.1A10.1 10.1 0 1 0 12 1.9Z" },
            { stroke: "#0b0b0f", width: 0.55, path: "M12 2V22M12 12L4.6 5.2M12 12L19.4 5.2M12 12L5.4 19.6M12 12L18.6 19.6M2 12.6H22M8.6 8.9Q12 7.2 15.4 8.9M5.6 6.2Q12 2.6 18.4 6.2M8.9 15.5Q12 17.2 15.1 15.5M6.4 18.4Q12 21.8 17.6 18.4" },
            { fill: "#0b0b0f", path: "M3.2 8.6C6.6 8.4 10.2 10.6 11.2 14.8C8.4 16.6 5 15.8 3.6 12.8C3 11.4 2.9 9.9 3.2 8.6ZM20.8 8.6C17.4 8.4 13.8 10.6 12.8 14.8C15.6 16.6 19 15.8 20.4 12.8C21 11.4 21.1 9.9 20.8 8.6Z" },
            { fill: "#ffffff", path: "M4.3 9.8C6.8 9.9 9.2 11.5 10 14.2C8 15.2 5.7 14.5 4.7 12.4C4.3 11.5 4.2 10.6 4.3 9.8ZM19.7 9.8C17.2 9.9 14.8 11.5 14 14.2C16 15.2 18.3 14.5 19.3 12.4C19.7 11.5 19.8 10.6 19.7 9.8Z" }
        ],
        // The phone's home screen: a short date beside the weather, and a
        // small AM/PM by a 12-hour time.
        phone: { dateFormat: "ddd, d MMM", dateInline: true, meridiem: true }
    })

    // Every role is drawn, so nothing keeps Normal's look.
    readonly property Component comicBar: Component { ComicBar {} }
    readonly property Component comicPanel: Component { ComicPanel {} }
    readonly property Component bubble: Component { Bubble {} }
    readonly property Component pill: Component { Pill {} }
    readonly property Component titleStrip: Component { TitleStrip {} }
    readonly property Component comicCard: Component { ComicCard {} }
    readonly property Component comicButton: Component { ComicButton {} }
    readonly property Component scrim: Component { Scrim {} }
    readonly property Component comicDevice: Component { ComicDevice {} }
    readonly property Component comicControl: Component { ComicControl {} }
    readonly property Component comicTrack: Component { ComicTrack {} }
    readonly property Component comicKnob: Component { ComicKnob {} }
    readonly property Component caption: Component { Caption {} }
    readonly property Component comicTile: Component { ComicTile {} }
    readonly property Component starburst: Component { Starburst {} }
    readonly property Component tag: Component { Tag {} }
    readonly property Component inkStrip: Component { InkStrip {} }
    readonly property Component comicKey: Component { ComicKey {} }
    // Keyboard workspace switches: a little Spider-Man swings you over
    // (Swing). Hyprland's slide and the swing share this curve and length;
    // the figures are built into Paths.dataDir/sprites (sprites/build.py).
    readonly property Component swing: Component { Swing {} }
    workspaceSwitch: ({ overlay: swing, curve: [0.5, 0, 0.3, 1.12], ms: 500 })
    // Now and then he drops in upside down on his web, waves and reels back
    // up (components/visitor plays it).
    readonly property Component visitDrop: Component { Visit.VisitDrop {} }
    readonly property Component visitHang: Component { Visit.VisitHang {} }
    readonly property Component visitWave: Component { Visit.VisitWave {} }
    readonly property Component visitReelUp: Component { Visit.VisitReelUp {} }
    visitor: [visitDrop, visitHang, visitWave, visitReelUp]
    figures: "sprites"

    frames: ({
        bar: comicBar, panel: comicPanel, bubble: bubble, osd: comicPanel, pill: pill,
        title: titleStrip, card: comicCard, button: comicButton, scrim: scrim,
        device: comicDevice, control: comicControl, track: comicTrack, knob: comicKnob,
        caption: caption, tile: comicTile, badge: starburst, tag: tag, strip: inkStrip, key: comicKey
    })
}

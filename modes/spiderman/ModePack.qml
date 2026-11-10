import QtQuick
import qs.core
import "hang"

// Spider-Man, comic first: flat red and blue, black ink, a yellow pop.
// Round 1: colours, the app palette, wallpapers, the cursor and borders.
// Round 2: every surface drawn as a comic panel (frames, style).
// Round 3: the web swing between workspaces (Swing).
// Round 4: panels and popups hang off webs (hang/).
ModeDef {
    name: "spiderman"
    displayName: "Spider-Man"
    lockTheme: ""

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
    choreographies: ({ panel: hang, spotlight: hang, osd: strand, switcher: strand, window: pinned, sysmon: cobwebbed, popup: bubbleWeb })
    lingerMs: 1200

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
        // The bar's Vesta button: Spider-Man's mask (original drawing, an
        // SVG path in a 24 x 24 box).
        vestaIcon: "M12 1.8C7.6 1.8 4.6 5.2 4.6 10.2C4.6 15.6 8 20.6 12 22.2C16 20.6 19.4 15.6 19.4 10.2C19.4 5.2 16.4 1.8 12 1.8ZM6 8.6C8.4 8.9 10.4 10.6 11 13.4C9.3 14.9 7.2 14.5 6.2 12.6C5.7 11.3 5.6 9.9 6 8.6ZM18 8.6C15.6 8.9 13.6 10.6 13 13.4C14.7 14.9 16.8 14.5 17.8 12.6C18.3 11.3 18.4 9.9 18 8.6Z",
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
    figures: "sprites"

    frames: ({
        bar: comicBar, panel: comicPanel, bubble: bubble, osd: comicPanel, pill: pill,
        title: titleStrip, card: comicCard, button: comicButton, scrim: scrim,
        device: comicDevice, control: comicControl, track: comicTrack, knob: comicKnob,
        caption: caption, tile: comicTile, badge: starburst, tag: tag, strip: inkStrip, key: comicKey
    })
}

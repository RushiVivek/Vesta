pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/palette.js" as P

// The colours, font and sizes every component draws with.
// A mode may bring its own colours. Normal mode's colours come from the
// wallpaper or a palette family, in the dark or light version (Settings);
// anything unreadable falls back to Catppuccin so nothing goes blank.
Singleton {
    id: root

    readonly property string normalSource: P.source(Settings.normalPalette, Settings.scheme)
    // Re-read whenever its path (the scheme) changes; text() alone isn't
    // something a binding notices.
    readonly property var fallback: {
        fallbackFile.path;
        return parse(fallbackFile.text());
    }
    // The last good Normal palette and the source it came from; null while
    // the source can't be read, so `palette` follows the fallback live (a
    // copy taken then could still be the other scheme's).
    property var normalPalette: null
    property string normalPaletteSource: ""

    // A mode with its own colours wins; Normal (colors: null) uses normalPalette.
    readonly property var palette: P.complete(Mode.colors) ?? normalPalette ?? fallback

    // Colours fade to their new values (new wallpaper, mode switch, scheme
    // switch) instead of jumping: `progress` runs 0 -> 1 and each colour is
    // blended from what was showing to the new palette. (A Behavior per
    // colour would be simpler, but crashes Quickshell when Theme is created.)
    readonly property color base: blend("base")
    readonly property color surface: blend("surface")
    readonly property color overlay: blend("overlay")
    readonly property color text: blend("text")
    readonly property color subtext: blend("subtext")
    readonly property color accent: blend("accent")
    // Not a binding: in this Qt a binding on a property named on<Capital>
    // reads back black, so it's set by hand whenever the blend moves.
    property color onAccent
    readonly property color urgent: blend("urgent")
    // Optional roles (palette.js): black ink lines and a second accent.
    readonly property color ink: blend("ink")
    readonly property color highlight: blend("highlight")

    property var fadeFrom: palette
    property var fadeTo: palette
    property real progress: 1

    onProgressChanged: onAccent = blend("onAccent")
    onFadeToChanged: onAccent = blend("onAccent")
    onFadeFromChanged: onAccent = blend("onAccent")
    Component.onCompleted: onAccent = blend("onAccent")

    function blend(role: string): color {
        const a = Qt.color(fadeFrom[role]);
        const b = Qt.color(fadeTo[role]);
        const t = progress;
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }

    onPaletteChanged: {
        // The first palette read at startup replaces the placeholder
        // fallback; fading from that would look like a colour change.
        if (normalPaletteSource === "") {
            fadeFrom = fadeTo = palette;
            return;
        }
        // Start from what's on screen, so a change mid-fade doesn't jump.
        const showing = {};
        for (const role of P.ROLES.concat(Object.keys(P.OPTIONAL_ROLES)))
            showing[role] = blend(role);
        fadeFrom = showing;
        fadeTo = palette;
        fade.restart();
    }

    NumberAnimation {
        id: fade
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: 300
        easing.type: Easing.InOutQuad
    }

    // Vesta's own text, from the mode (ModeDef.style.bodyFont).
    readonly property string fontFamily: Mode.style("bodyFont") ?? "Inter"
    readonly property real bodyScale: Mode.style("bodyScale") ?? 1
    // Icons are Nerd Font glyphs (see components/bar/lib/icons.js).
    readonly property string iconFont: "FantasqueSansM Nerd Font"
    // From the mode (ModeDef.style); the fallbacks cover startup, before
    // the packs load.
    // How round corners are (ModeDef.style.corners): 1 as each component
    // draws them, 0 square.
    readonly property real corners: Mode.style("corners") ?? 1
    readonly property int radius: Math.round(10 * corners)
    // Headings (ModeTitle) and the bar clock; body text stays fontFamily.
    readonly property string titleFont: Mode.style("titleFont") ?? fontFamily
    readonly property int titleWeight: Mode.style("titleWeight") ?? Font.DemiBold
    readonly property real titleScale: Mode.style("titleScale") ?? 1
    readonly property int spacing: 8
    // The bar's height; panels that draw over reserved space leave it clear.
    readonly property int barHeight: 36

    // A corner radius a component picked (a pill's height / 2, a 4 px
    // tile), as the mode wants it. Things round by meaning (a switch's knob,
    // a dot, the power ring) keep their own radius instead.
    // A text size a component picked, in the mode's body font: bigger for a
    // font that runs small.
    function body(px: real): int {
        return Math.round(px * bodyScale);
    }
    // A heading or display size (the phone's big time), in the mode's
    // heading lettering: bigger for narrow capitals.
    function title(px: real): int {
        return Math.round(px * titleScale);
    }

    function corner(r: real): real {
        return r * corners;
    }

    function parse(text) {
        try {
            return P.complete(JSON.parse(text));
        } catch (e) {
            return null;
        }
    }

    // "palettes/..." lives in the shell, "wallpaper/..." in the cache.
    function pathOf(src: string): string {
        const prefix = "wallpaper/";
        return src.startsWith(prefix)
            ? Paths.cacheDir + "/" + src.slice(prefix.length)
            : Paths.shellDir + "/" + src;
    }

    function take(parsed) {
        // Palette before source: onPaletteChanged reads the old source to
        // tell the first load (source "") from a real change.
        normalPalette = P.next(normalPalette, normalPaletteSource, parsed, normalSource, null);
        normalPaletteSource = normalSource;
    }

    FileView {
        id: fallbackFile
        path: root.pathOf(P.fallbackSource(Settings.scheme))
        blockLoading: true
    }

    FileView {
        path: root.pathOf(root.normalSource)
        // The wallpaper palette is rewritten whenever the wallpaper changes.
        watchChanges: true
        onFileChanged: reload()
        // No wallpaper palette yet is normal (nothing has generated one).
        printErrors: false
        onLoaded: root.take(root.parse(text()))
        onLoadFailed: root.take(null)
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/palette.js" as P

// The colours, font and sizes every component draws with.
// A mode may bring its own colours. Normal mode's colours come from the
// wallpaper or a preset (Settings); anything unreadable falls back to
// Catppuccin Mocha so nothing goes blank.
Singleton {
    id: root

    readonly property var fallback: P.validate(JSON.parse(fallbackFile.text()))
    property var normalPalette: fallback
    // A mode with its own colours wins; Normal (colors: null) uses normalPalette.
    readonly property var palette: P.validate(Mode.colors) ?? normalPalette

    readonly property color base: palette.base
    readonly property color surface: palette.surface
    readonly property color overlay: palette.overlay
    readonly property color text: palette.text
    readonly property color subtext: palette.subtext
    readonly property color accent: palette.accent
    readonly property color onAccent: palette.onAccent
    readonly property color urgent: palette.urgent

    readonly property string fontFamily: "Inter"
    // Icons are Nerd Font glyphs (see components/bar/lib/icons.js).
    readonly property string iconFont: "FantasqueSansM Nerd Font"
    readonly property int radius: 10
    readonly property int spacing: 8

    function parse(text) {
        try {
            return P.validate(JSON.parse(text));
        } catch (e) {
            return null;
        }
    }

    FileView {
        id: fallbackFile
        path: Paths.shellDir + "/palettes/catppuccin-mocha.json"
        blockLoading: true
    }

    FileView {
        path: Settings.normalPalette === "wallpaper"
            ? Paths.cacheDir + "/palette.json"
            : Paths.shellDir + "/palettes/" + Settings.normalPalette + ".json"
        // The wallpaper palette is rewritten whenever the wallpaper changes.
        watchChanges: true
        onFileChanged: reload()
        // No wallpaper palette yet is normal (nothing has generated one).
        printErrors: false
        onLoaded: root.normalPalette = root.parse(text()) ?? root.fallback
        onLoadFailed: root.normalPalette = root.fallback
    }
}

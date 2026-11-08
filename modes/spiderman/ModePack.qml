import QtQuick
import qs.core

// Spider-Man, comic first: flat red and blue, black ink, a yellow pop.
// Round 1 is the switch itself: colours, the app palette, wallpapers, the
// cursor and borders. Choreographies are left to Normal until round 2.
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
}

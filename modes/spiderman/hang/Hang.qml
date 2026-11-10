import QtQuick
import qs.core

// Small panels (quick settings, menus, the spotlight, the OSD, Alt+Tab):
// Spider-Man drops in, webs the panel and pulls it down as he leaves; it
// bounces into place and hangs from a strand to the top of the screen. On
// close his hand pops down and yanks it back up. When he doesn't come
// (Settings: how often; `allowFigure: false` for things that repeat), the
// strand does it alone.
SpriteChoreography {
    fallbackStrip: Qt.resolvedUrl("../art/web.png")
    enterSequence: [
        Component { DropIn {} },
        Component { PullIn {} }
    ]
    exitSequence: [
        Component { Yank {} }
    ]
}

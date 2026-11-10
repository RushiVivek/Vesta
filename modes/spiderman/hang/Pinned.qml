import QtQuick
import qs.core

// Settings: drops in and bounces into the middle, hanging on two webs to the
// edges of the screen. Closing, one web snaps and it swings off. No Spidey
// (its webs do the work).
SpriteChoreography {
    allowFigure: false
    fallbackStrip: Qt.resolvedUrl("../art/web.png")
    enterSequence: [
        Component { PinDrop {} }
    ]
    exitSequence: [
        Component { SwingOff {} }
    ]
}

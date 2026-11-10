import QtQuick
import qs.core

// A full-screen panel (the system monitor): it falls into place and
// Spider-Man, falling with it, shoots webs at its two top corners; they
// burst into cobwebs sticking it to the bar. Closing, one cobweb gives and
// it swings off. Without him the cobwebs just splat in.
SpriteChoreography {
    id: root

    fallbackStrip: Qt.resolvedUrl("../art/web.png")
    enterSequence: [
        Component { FallWith {} },
        Component { CornerShots {} }
    ]
    exitSequence: [
        Component { SwingOff { cobwebs: true } }
    ]

    // The cobwebs (pose.cobwebs), over everything in the window.
    Item {
        parent: root.Window.window ? root.Window.window.contentItem : root
        z: 1001
        Repeater {
            model: root.pose?.cobwebs ?? []
            Cobweb {
                required property var modelData
                x: modelData.x
                y: modelData.y
                corner: modelData.corner
                t: modelData.t
                size: 70 * (root.screenSize.height || 1080) / 1080
            }
        }
    }
}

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
        // A count, not the array: the cobwebs stay built and just move.
        Repeater {
            model: root.pose?.cobwebs?.length ?? 0
            Cobweb {
                required property int index
                readonly property var web: root.pose?.cobwebs?.[index] ?? null
                visible: web !== null && t > 0
                x: web?.x ?? 0
                y: web?.y ?? 0
                corner: web?.corner ?? "tl"
                t: web?.t ?? 0
                size: 70 * (root.screenSize.height || 1080) / 1080
            }
        }
    }
}

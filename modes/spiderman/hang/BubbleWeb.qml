import QtQuick
import qs.core

// Notification bubbles: shot down on a web from the top of the screen.
// Clicked (or cleared), the web stretches and snaps and the bubble flies
// off, or Spider-Man pops in at the edge and yanks it away; timing out (or
// closed by its app) the web just reels it up. On an urgent one he clings
// to its side and leaves with it.
SpriteChoreography {
    id: root

    // He may pop in to yank a clicked one (by chance); urgent ones always.
    // Webs under the bubbles: a lower one's passes behind those above.
    layerZ: -1
    // He's drawn over them, though: clinging to an urgent one's side, the
    // bubble hid half of him.
    figureZ: 1000
    fallbackStrip: Qt.resolvedUrl("../art/web.png")
    enterSequence: [
        Component { ShotDown {} },
        Component { Cling {} }
    ]
    exitSequence: [
        Component { ReelUp {} }
    ]
    property list<Component> flickSequence: [
        Component { Flick {} }
    ]
    readonly property var flickMoves: flickSequence.map(c => c.createObject(root))

    function exitFor(reason: string): var {
        return reason === "clicked" || reason === "cleared" ? flickMoves : exitMoves;
    }
}

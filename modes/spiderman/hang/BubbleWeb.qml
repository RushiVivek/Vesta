import QtQuick
import qs.core

// Notification bubbles: shot down on a web from the top of the screen.
// Clicked (or cleared), the web stretches and snaps and the bubble flies
// off; timing out (or closed by its app) the web just reels it up. On an
// urgent one Spider-Man clings to its side and leaves with it.
SpriteChoreography {
    id: root

    allowFigure: urgent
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

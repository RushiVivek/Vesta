import QtQuick
import qs.core
import "moves"

// The workspace swing: a small Spider-Man runs in, fires a web at the
// incoming workspace's edge (the switch goes then), swings across as it
// slides in, lets go, lands and disappears. Each step is a move in moves/;
// the engine (core/SpriteSwitch) plays them and chains quick presses. The
// figure comes from the sprites the user built (sprites/build.py); without
// them only the web plays, drawn with art/web.png.
SpriteSwitch {
    fallbackStrip: Qt.resolvedUrl("art/web.png")

    leadSequence: [
        Component { RunIn {} },
        Component { WebShot { fires: true } },
        Component { WebSwing {} },
        Component { LetGo {} },
        Component { Land {} }
    ]

    // A quick press while he's out (the same way: the next web; the other
    // way: straight back), or a switch Vesta didn't start.
    chainSequence: [
        Component { WebShot { quick: true } },
        Component { WebSwing {} },
        Component { LetGo {} },
        Component { Land {} }
    ]
}

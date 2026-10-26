import QtQuick

// The wallpapers as cards around the current one, placed by the style
// (carousel.js). Every card exists, but only those near the middle load a
// preview, so a long folder stays light. Clicking a card emits `picked`; the
// window decides what that means (move to it, or set the middle one).
Item {
    id: root

    property var items: []
    property int current: 0
    property string style: "flat"
    // The middle card's box: the screen's shape.
    property real cardW: 600
    property real cardH: 340
    signal picked(int index)

    Repeater {
        model: root.items

        Card {
            current: root.current
            style: root.style
            cardW: root.cardW
            cardH: root.cardH
            onPicked: i => root.picked(i)
        }
    }
}

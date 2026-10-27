import QtQuick
import "../../services/lib/carousel.js" as C

// The wallpapers as cards around the current one, placed by the style
// (carousel.js), as cards or, for the Slices style, slanted strips. Only the cards the style shows exist, plus one waiting just
// past each edge, so a folder of thousands stays light. A card keeps its
// wallpaper's index while it stays in that window, so moving by one slides
// the same cards along instead of building new ones. Clicking a card emits
// `picked`; the window decides what that means (move to it, or set it).
Item {
    id: root

    property var items: []
    property int current: 0
    property string style: "flat"
    // Off (no cards at all) while the picker is closed.
    property bool active: true
    // The middle card's box: the screen's shape.
    property real cardW: 600
    property real cardH: 340
    signal picked(int index)

    // Cards on each side: what the style shows, and one more coming in.
    readonly property int reach: C.reach(style) + 1

    // The item indices that should have a card, in order.
    function wanted(): var {
        const out = [];
        if (!active || items.length === 0)
            return out;
        const lo = Math.max(0, current - reach);
        const hi = Math.min(items.length - 1, current + reach);
        for (let i = lo; i <= hi; i++)
            out.push(i);
        return out;
    }

    // Brings `cards` to the wanted indices: drops the ones that left, adds the
    // new ones in place, and leaves the rest (and their animations) alone.
    function sync() {
        const want = wanted();
        for (let r = cards.count - 1; r >= 0; r--) {
            if (want.indexOf(cards.get(r).i) < 0)
                cards.remove(r);
        }
        let r = 0;
        for (const i of want) {
            if (r < cards.count && cards.get(r).i === i) {
                r++;
                continue;
            }
            cards.insert(r, { i: i });
            r++;
        }
    }

    onItemsChanged: sync()
    onCurrentChanged: sync()
    onReachChanged: sync()
    onActiveChanged: sync()
    Component.onCompleted: sync()

    ListModel {
        id: cards
    }

    // Slices are a different shape of delegate; only one repeater has a model.
    Repeater {
        model: root.style === "slices" ? cards : null

        Slice {
            required property int i
            itemIndex: i
            item: root.items[i] ?? null
            current: root.current
            cardW: root.cardW
            cardH: root.cardH
            onPicked: n => root.picked(n)
        }
    }

    Repeater {
        model: root.style === "slices" ? null : cards

        Card {
            required property int i
            itemIndex: i
            item: root.items[i] ?? null
            current: root.current
            style: root.style
            cardW: root.cardW
            cardH: root.cardH
            onPicked: n => root.picked(n)
        }
    }
}

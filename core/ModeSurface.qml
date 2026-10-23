import QtQuick

// Wrap anything that appears/disappears in this. The active mode decides
// how it moves (its choreography for `kind`), so components never hard-code
// animations and every mode can restyle every component.
Item {
    id: root

    property string kind
    property bool shown: true
    property Item anchorItem: null
    default property alias content: holder.data

    // Not anchored: choreographies move it by changing its position.
    Item {
        id: holder
        width: root.width
        height: root.height
        visible: false
        opacity: 0
    }

    Loader {
        sourceComponent: Mode.choreography(root.kind)
        onLoaded: {
            item.anchorItem = Qt.binding(() => root.anchorItem);
            item.shown = Qt.binding(() => root.shown);
            item.target = holder;
        }
    }
}

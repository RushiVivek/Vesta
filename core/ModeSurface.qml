import QtQuick

// Wrap anything that appears/disappears in this. The active mode decides
// how it moves (its choreography for `kind`), so components never hard-code
// animations and every mode can restyle every component.
Item {
    id: root

    property string kind
    property bool shown: true
    property Item anchorItem: null
    // Handed to the choreography (see Choreography).
    property string reason: ""
    property bool urgent: false
    property Item body: null
    // What the mode draws over it, from the edges (see Choreography.cover).
    readonly property var cover: choreography.item?.cover ?? ({ left: 0, right: 0 })
    default property alias content: holder.data

    // Not anchored: choreographies move it by changing its position.
    Item {
        id: holder
        width: root.width
        height: root.height
        visible: false
        opacity: 0
    }

    // The first choreography plays the entrance of something that's born
    // showing (a new popup, the bar at startup); a later one (mode switch)
    // takes over in place. A choreography snaps to `shown` when it gets its
    // target, so the order of the two assignments decides which happens.
    property bool _entered: false
    // Under reduce motion everything counts as entered, so turning it off
    // again takes over in place instead of replaying an entrance.
    Binding {
        target: root
        property: "_entered"
        value: true
        when: Settings.reduceMotion
        restoreMode: Binding.RestoreNone
    }

    Loader {
        id: choreography
        // Reduce motion: no choreography, so the instant path below runs.
        active: !Settings.reduceMotion
        sourceComponent: Mode.choreography(root.kind)
        onLoaded: {
            item.anchorItem = Qt.binding(() => root.anchorItem);
            item.reason = Qt.binding(() => root.reason);
            item.urgent = Qt.binding(() => root.urgent);
            item.body = Qt.binding(() => root.body);
            if (root._entered) {
                item.shown = Qt.binding(() => root.shown);
                item.target = holder;
            } else {
                item.target = holder;
                item.shown = Qt.binding(() => root.shown);
                root._entered = true;
            }
        }
    }

    // No choreography for this kind (a mode set it to null, or no mode
    // defines the kind): show and hide instantly rather than never.
    Binding {
        target: holder
        property: "visible"
        value: root.shown
        when: choreography.item === null
        restoreMode: Binding.RestoreNone
    }
    Binding {
        target: holder
        property: "opacity"
        value: 1
        when: choreography.item === null
        restoreMode: Binding.RestoreNone
    }
}

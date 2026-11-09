import QtQuick

// A comic panel box: a flat fill with an ink outline and a hard shadow
// (an offset copy in ink, no blur). The shadow takes room from inside the
// box, so nothing is drawn outside it.
Item {
    id: root

    property color fill
    property color stroke
    property real strokeWidth: 3
    property real shadow: 6
    property real radius: 0
    // Halftone strength; 0 for none. Only for square boxes (the dots are
    // clipped to a rectangle).
    property real dots: 0

    // An opaque box hides most of its shadow, so the shadow is one offset
    // copy (it follows a rounded shape). A see-through box (a card drawn over
    // a workspace's windows) would show it through itself, so its shadow is
    // only the two strips outside the box.
    readonly property bool opaque: fill.a >= 1

    Rectangle {
        // Smooth edges when a component turns the box (a tilted caption).
        antialiasing: true
        objectName: "shadowFull"
        x: root.shadow
        y: root.shadow
        width: root.width - root.shadow
        height: root.height - root.shadow
        radius: root.radius
        color: root.stroke
        visible: root.shadow > 0 && root.opaque
    }
    Rectangle {
        antialiasing: true
        objectName: "shadowRight"
        x: root.width - root.shadow
        y: root.shadow
        width: root.shadow
        height: root.height - root.shadow
        color: root.stroke
        visible: root.shadow > 0 && !root.opaque
    }
    Rectangle {
        antialiasing: true
        objectName: "shadowBottom"
        x: root.shadow
        y: root.height - root.shadow
        width: root.width - 2 * root.shadow
        height: root.shadow
        color: root.stroke
        visible: root.shadow > 0 && !root.opaque
    }

    Rectangle {
        id: body
        antialiasing: true
        objectName: "inkBody"
        width: root.width - root.shadow
        height: root.height - root.shadow
        radius: root.radius
        color: root.fill

        Halftone {
            anchors.fill: parent
            anchors.margins: root.strokeWidth
            strength: root.dots
            visible: root.dots > 0
        }

        // The outline on top of the dots.
        Rectangle {
            anchors.fill: parent
            antialiasing: true
            radius: root.radius
            color: "transparent"
            border.width: root.strokeWidth
            border.color: root.stroke
        }
    }
}

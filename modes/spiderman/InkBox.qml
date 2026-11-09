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

    Rectangle {
        x: root.shadow
        y: root.shadow
        width: root.width - root.shadow
        height: root.height - root.shadow
        radius: root.radius
        color: root.stroke
        visible: root.shadow > 0
    }

    Rectangle {
        id: body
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
            radius: root.radius
            color: "transparent"
            border.width: root.strokeWidth
            border.color: root.stroke
        }
    }
}

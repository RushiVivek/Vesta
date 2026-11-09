import QtQuick
import qs.core

// Normal's frame for every role: exactly what the component asked for, so
// Normal looks the way the components drew themselves before modes could
// restyle them.
Frame {
    id: root

    Rectangle {
        objectName: "fill"
        anchors.fill: parent
        radius: root.radius
        color: root.color
        border.width: root.borderWidth
        border.color: root.borderColor
    }
}

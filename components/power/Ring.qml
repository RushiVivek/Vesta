import QtQuick
import QtQuick.Shapes
import qs.core
import "../../services/lib/power.js" as P

// The six actions round a circle, clockwise from the top, with the selected
// one's name in the middle. `progress` (0-1) is how far the hold has got: it
// fills an outline round the selected option. Only draws and reports the
// pointer; PowerScreen decides what a press means.
Item {
    id: root

    property int selected: -1
    property bool holding: false
    property real progress: 0
    signal hovered(int index)
    signal pressed(int index)
    signal released

    readonly property int buttonSize: 84
    readonly property int radius: 150

    width: 2 * radius + buttonSize + 16
    height: width

    // The middle: what's selected and what to do next.
    Rectangle {
        anchors.centerIn: parent
        width: 160
        height: 160
        radius: width / 2
        color: Theme.base
        border.width: 1
        border.color: Theme.overlay

        Column {
            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.selected >= 0 ? P.ACTIONS[root.selected].name : "Power"
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.holding ? "Keep holding" : root.selected >= 0 ? "Hold " + P.ACTIONS[root.selected].key.toUpperCase() + " or Enter" : "Hold a letter"
                color: Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }
        }
    }

    Repeater {
        model: P.ACTIONS

        Item {
            id: option

            required property var modelData
            required property int index
            readonly property bool chosen: index === root.selected
            readonly property real angle: -Math.PI / 2 + index * 2 * Math.PI / P.ACTIONS.length

            width: root.buttonSize
            height: root.buttonSize
            x: root.width / 2 + root.radius * Math.cos(angle) - width / 2
            y: root.height / 2 + root.radius * Math.sin(angle) - height / 2

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: option.chosen ? Theme.surface : Theme.base
                border.width: option.chosen ? 2 : 1
                border.color: option.chosen ? Theme.accent : Theme.overlay

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: String.fromCodePoint(option.modelData.icon)
                        color: option.chosen ? Theme.accent : Theme.text
                        font.family: Theme.iconFont
                        font.pixelSize: 24
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: option.modelData.name
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                    // The letter to hold.
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: option.modelData.key.toUpperCase()
                        color: option.chosen ? Theme.accent : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }
            }

            // The hold, filling clockwise from the top.
            Shape {
                anchors.fill: parent
                anchors.margins: -6
                visible: option.chosen && root.progress > 0
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: Theme.accent
                    strokeWidth: 4
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: option.width / 2 + 6
                        centerY: option.height / 2 + 6
                        radiusX: option.width / 2 + 3
                        radiusY: option.height / 2 + 3
                        startAngle: -90
                        sweepAngle: 360 * root.progress
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.hovered(option.index)
                onPressed: root.pressed(option.index)
                onReleased: root.released()
                onCanceled: root.released()
                // Sliding off the option while holding lets go too.
                onExited: if (pressed)
                    root.released()
            }
        }
    }
}

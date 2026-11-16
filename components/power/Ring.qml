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
    // The rest of the power view's interface (see PowerScreen), which a
    // ring has no use for.
    property bool shown: false
    property int ran: -1
    property var holdBy: ""
    readonly property bool fullScreen: false
    signal hovered(int index)
    signal pressed(int index)
    signal released

    readonly property int buttonSize: 84
    readonly property int radius: 150

    width: 2 * radius + buttonSize + 16
    height: width

    // The middle: what's selected and what to do next.
    ModeFrame {
        role: "button"
        anchors.centerIn: parent
        width: 160
        height: 160
        radius: width / 2
        color: Theme.base
        borderWidth: 1
        borderColor: Theme.overlay

        Column {
            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.selected >= 0 ? P.ACTIONS[root.selected].name : "Power"
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(17)
                font.weight: Font.DemiBold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.holding ? "Keep holding" : root.selected >= 0 ? "Hold " + P.ACTIONS[root.selected].key.toUpperCase() + " or Enter" : "Hold a letter"
                color: Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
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
            readonly property var at: P.position(index)

            width: root.buttonSize
            height: root.buttonSize
            x: root.width / 2 + root.radius * at.x - width / 2
            y: root.height / 2 + root.radius * at.y - height / 2

            ModeFrame {
                role: "button"
                id: ringButton
                active: option.chosen
                anchors.fill: parent
                radius: width / 2
                color: option.chosen ? Theme.surface : Theme.base
                borderWidth: option.chosen ? 2 : 1
                borderColor: option.chosen ? Theme.accent : Theme.overlay

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: String.fromCodePoint(option.modelData.icon)
                        // The colours that read on the button (ink on a
                        // chosen comic button).
                        color: option.chosen ? ringButton.emphasis : ringButton.foreground
                        font.family: Theme.iconFont
                        font.pixelSize: 24
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: option.modelData.name
                        color: ringButton.foreground
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(11)
                    }
                    // The letter to hold.
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: option.modelData.key.toUpperCase()
                        color: option.chosen ? ringButton.emphasis : ringButton.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(11)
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

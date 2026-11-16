import QtQuick
import QtQuick.Shapes
import qs.core
import "lib/skyline.js" as K

// One building of the skyline: an inked body with lit windows, its number
// at the foot, and a screen on its face (`screen`: where the layout puts
// the workspace's WorkspaceCard). The selected one glows yellow round its
// screen and shows a ticker of its apps underneath. The half-built one (the
// spare empty workspace) is a dashed outline with a crane line.
Item {
    id: root

    property int workspace
    // The screen's rect, in this building's coordinates.
    property rect screen
    property bool half: false
    property bool selected: false
    // The selected building's apps, upper-cased and joined.
    property string ticker: ""
    // Holds the screen's card, drawn between the glow and the ring.
    readonly property alias slot: slot

    readonly property real ink: 3

    // The body.
    Rectangle {
        visible: !root.half
        anchors.fill: parent
        color: "#1d1d2b"
        border.color: Theme.ink
        border.width: root.ink
    }

    // Lit windows, a few per building, placed by its number; none over
    // the screen.
    Repeater {
        model: root.half ? 0 : 10

        Rectangle {
            required property int index
            readonly property real cw: root.width * 0.07
            readonly property real ch: cw * 1.25
            x: root.width * 0.08 + K.frac(root.workspace * 32 + index, 11) * (root.width * 0.84 - cw)
            y: root.height * 0.04 + K.frac(root.workspace * 32 + index, 12) * (root.height * 0.88 - ch)
            width: cw
            height: ch
            color: Theme.highlight
            opacity: 0.4
            visible: x + width < root.screen.x || x > root.screen.x + root.screen.width || y + height < root.screen.y || y > root.screen.y + root.screen.height + root.screen.height * 0.25
        }
    }

    // Half-built: a dashed outline, a crane line over it.
    Shape {
        visible: root.half
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Qt.rgba(0.11, 0.11, 0.17, 0.85)
            strokeColor: Theme.ink
            strokeWidth: root.ink
            strokeStyle: ShapePath.DashLine
            dashPattern: [3, 2]
            startX: 0
            startY: 0
            PathLine { x: root.width; y: 0 }
            PathLine { x: root.width; y: root.height }
            PathLine { x: 0; y: root.height }
            PathLine { x: 0; y: 0 }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.ink
            strokeWidth: root.ink
            startX: root.width * 0.2
            startY: 0
            PathLine { x: root.width * 0.2; y: -root.height * 0.45 }
            PathLine { x: root.width * 1.05; y: -root.height * 0.45 }
        }
    }

    // The screen's glow: brighter on the selected one.
    Repeater {
        model: 3

        Rectangle {
            required property int index
            readonly property real grow: (index + 1) * (root.selected ? 6 : 4)
            x: root.screen.x - grow
            y: root.screen.y - grow
            width: root.screen.width + 2 * grow
            height: root.screen.height + 2 * grow
            color: root.selected ? Theme.highlight : "#ffdc78"
            opacity: (root.selected ? 0.22 : 0.1) / (index + 1)
            visible: !root.half
        }
    }

    Item {
        id: slot
        x: root.screen.x
        y: root.screen.y
        width: root.screen.width
        height: root.screen.height
    }

    // The screen's frame: inked, the selected one ringed in yellow.
    Rectangle {
        x: root.screen.x - (root.selected ? 6 : root.ink)
        y: root.screen.y - (root.selected ? 6 : root.ink)
        width: root.screen.width + 2 * (root.selected ? 6 : root.ink)
        height: root.screen.height + 2 * (root.selected ? 6 : root.ink)
        color: "transparent"
        border.color: root.selected ? Theme.highlight : Theme.ink
        border.width: root.selected ? 6 : root.ink
    }

    // The ticker: what's running on the selected one.
    Rectangle {
        visible: root.selected && root.ticker !== ""
        x: root.screen.x
        y: root.screen.y + root.screen.height + root.screen.height * 0.08
        width: root.screen.width
        height: tickerText.implicitHeight + 6
        color: Theme.ink
        clip: true

        Text {
            id: tickerText
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.ticker
            color: Theme.highlight
            font.family: Mode.style("titleFont")
            font.pixelSize: Math.round(Math.max(13, root.screen.height * 0.09))
            font.letterSpacing: 1
        }
    }

    // The number at its foot.
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.03
        text: root.workspace
        color: root.half ? Theme.text : Theme.highlight
        font.family: Mode.style("titleFont")
        font.pixelSize: Math.round(Math.max(20, root.screen.height * (root.selected ? 0.24 : 0.2)))
        style: Text.Outline
        styleColor: Theme.ink
    }
}

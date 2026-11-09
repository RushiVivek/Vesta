import QtQuick
import qs.core

// A number with − and + beside it (the mouse wheel works too). Shows
// `text` when set, else the number with `suffix`.
Item {
    id: root

    property string label
    property int value
    property int from: 0
    property int to: 99
    property int step: 1
    // Past the end, wrap around (minutes on a clock) instead of stopping.
    property bool wrap: false
    property string suffix
    property string text
    signal moved(int value)

    function nudge(d: int) {
        let v = value + d * step;
        if (wrap) {
            const span = to - from + 1;
            v = ((v - from) % span + span) % span + from;
        } else {
            v = Math.max(from, Math.min(to, v));
        }
        if (v !== value)
            moved(v);
    }

    width: parent?.width ?? 0
    height: 40

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: root.label !== ""
        text: root.label
        color: "white"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(14)
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        PillButton {
            glyph: 0xF0374 // minus
            onClicked: root.nudge(-1)
        }
        Text {
            width: 64
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: root.text !== "" ? root.text : root.value + root.suffix
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(16)
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
        PillButton {
            glyph: 0xF0415 // plus
            onClicked: root.nudge(1)
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.nudge(event.angleDelta.y > 0 ? 1 : -1)
    }
}

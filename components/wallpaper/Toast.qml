import QtQuick
import qs.core

// A short message in the picker (a failed set, say) that fades after a few
// seconds. show() again replaces it and restarts the clock.
ModeFrame {
    id: root
    role: "panel"

    // `urgent` (an error) is ModeFrame's own: the mode may show it.

    function show(message: string, isUrgent: bool) {
        label.text = message;
        urgent = isUrgent;
        opacity = 1;
        timer.restart();
    }

    implicitWidth: Math.min(label.implicitWidth + 36, 640)
    implicitHeight: label.implicitHeight + 20
    radius: Math.min(height / 2, 18)
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.94)
    borderWidth: 1
    borderColor: urgent ? Theme.urgent : Qt.rgba(1, 1, 1, 0.1)
    opacity: 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: 200
        }
    }

    Text {
        id: label
        anchors.centerIn: parent
        width: Math.min(implicitWidth, 604)
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
    }

    Timer {
        id: timer
        interval: 4000
        onTriggered: root.opacity = 0
    }
}

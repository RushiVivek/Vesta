import QtQuick
import qs.core

// The small menu a right-click on a row opens: Close / Force kill.
ModeFrame {
    id: root
    role: "panel"

    // The row's key, or "" while closed.
    property string key: ""
    property bool canClose: true
    property bool canForce: true
    signal chose(bool force)

    width: 180
    height: column.implicitHeight + 12 + inset
    radius: Theme.radius
    color: Theme.base
    borderWidth: 1
    borderColor: Theme.overlay
    visible: key !== ""

    // Clicks inside the menu don't reach the rows behind it.
    MouseArea {
        anchors.fill: parent
    }

    Column {
        id: column
        x: 6
        y: 6
        width: parent.width - 12 - root.inset

        Repeater {
            model: [{ label: "Close", force: false }, { label: "Force kill", force: true }]

            Rectangle {
                required property var modelData
                readonly property bool enabled: modelData.force ? root.canForce : root.canClose

                width: column.width
                height: 34
                radius: Theme.radius - 4
                color: mouse.containsMouse && enabled ? Theme.surface : "transparent"
                opacity: enabled ? 1 : 0.4

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.enabled ? parent.modelData.label : parent.modelData.label + " (Protected)"
                    color: parent.modelData.force && parent.enabled ? root.alert : root.foreground
                    font.family: Theme.fontFamily
                    font.capitalization: root.capitalization
                    font.weight: root.strong ? Font.ExtraBold : Font.Normal
                    font.pixelSize: Theme.body(13)
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: parent.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (parent.enabled)
                        root.chose(parent.modelData.force)
                }
            }
        }
    }
}

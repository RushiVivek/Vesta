import QtQuick
import qs.core
import qs.services

// The small menu a right-click on a grid icon opens: that app's own
// actions ("New private window"). Picking one launches it.
ModeFrame {
    id: root
    role: "panel"

    property var entry: null
    signal done

    width: 240
    height: column.implicitHeight + 12 + inset
    radius: Theme.radius
    color: Theme.base
    borderWidth: 1
    borderColor: Theme.overlay
    visible: entry !== null

    // Clicks inside the menu don't reach the grid behind it.
    MouseArea {
        anchors.fill: parent
    }

    Column {
        id: column
        x: 6
        y: 6
        width: parent.width - 12 - root.inset

        Repeater {
            model: root.entry?.actions ?? []

            Rectangle {
                required property var modelData
                width: column.width
                height: 34
                radius: Theme.radius - 4
                color: mouse.containsMouse ? Theme.surface : "transparent"

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData.name
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(13)
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Apps.launchAction(root.entry, parent.modelData);
                        root.done();
                        LauncherPanel.close();
                    }
                }
            }
        }
    }
}

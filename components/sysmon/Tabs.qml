import QtQuick
import qs.core
import qs.services

// The two page tabs at the top of the system monitor: Apps and Hardware.
Row {
    id: root

    spacing: Theme.spacing

    Repeater {
        model: [{ id: "apps", label: "Apps" }, { id: "hardware", label: "Hardware" }]

        Rectangle {
            required property var modelData
            readonly property bool active: SysmonPanel.page === modelData.id

            width: label.implicitWidth + 36
            height: 34
            radius: Theme.corner(height / 2)
            color: active ? Theme.accent : (hover.hovered ? Theme.surface : "transparent")

            Text {
                id: label
                anchors.centerIn: parent
                text: parent.modelData.label
                color: parent.active ? Theme.onAccent : Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }

            HoverHandler {
                id: hover
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: SysmonPanel.page = parent.modelData.id
            }
        }
    }
}

import QtQuick
import qs.core
import qs.services

// The two page tabs at the top of the system monitor: Apps and Hardware.
Row {
    id: root

    spacing: Theme.spacing

    Repeater {
        model: [{ id: "apps", label: "Apps" }, { id: "hardware", label: "Hardware" }]

        ModeFrame {
            role: "control"
            id: tab
            textColor: SysmonPanel.page === modelData.id ? Theme.onAccent : Theme.text
            borderWidth: 0
            required property var modelData
            // ModeFrame's own `active`: the page showing.
            active: SysmonPanel.page === modelData.id

            width: label.implicitWidth + 36
            height: 34
            radius: Theme.corner(height / 2)
            color: active ? Theme.accent : (hover.hovered ? Theme.surface : "transparent")

            Text {
                id: label
                anchors.centerIn: parent
                text: tab.modelData.label
                color: tab.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(14)
                font.weight: tab.strong ? Font.ExtraBold : Font.DemiBold
                font.capitalization: tab.capitalization
            }

            HoverHandler {
                id: hover
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: SysmonPanel.page = tab.modelData.id
            }
        }
    }
}

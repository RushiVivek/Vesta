import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/clock.js" as C

// The alarms, earliest time first: tap one to change it, flip its switch to
// turn it on or off, + to add one.
Item {
    id: root

    readonly property var sorted: Alarms.alarms.slice().sort((a, b) => (a.hour * 60 + a.minute) - (b.hour * 60 + b.minute))

    Text {
        anchors.centerIn: parent
        visible: root.sorted.length === 0
        text: "No alarms"
        color: Qt.rgba(1, 1, 1, 0.6)
        font.family: Theme.fontFamily
        font.pixelSize: 15
    }

    ListView {
        anchors.fill: parent
        anchors.bottomMargin: 56
        clip: true
        spacing: 8
        model: root.sorted

        delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: 76
            radius: 18
            color: tap.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.1)

            MouseArea {
                id: tap
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: PhonePanel.enter("alarm:" + modelData.id)
            }
            Column {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.right: toggle.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                opacity: modelData.on ? 1 : 0.5

                Text {
                    text: Alarms.timeText(modelData.hour, modelData.minute)
                    color: "white"
                    font.family: Theme.fontFamily
                    font.pixelSize: 28
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }
                Text {
                    width: parent.width
                    text: [modelData.label, C.daysLabel(modelData.days)].filter(s => s !== "").join(" · ")
                        + (modelData.snoozeUntil > 0 ? " · snoozed" : "")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Qt.rgba(1, 1, 1, 0.7)
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }
            Switch {
                id: toggle
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                checked: modelData.on
                onToggled: on => Alarms.update(modelData.id, { on: on })
            }
        }
    }

    PillButton {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        primary: true
        glyph: 0xF0415 // plus
        text: "Alarm"
        onClicked: PhonePanel.enter("alarm:new")
    }
}

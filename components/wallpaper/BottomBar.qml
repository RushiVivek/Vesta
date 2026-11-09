import QtQuick
import qs.core
import "../../services/lib/units.js" as U

// The picker's bottom row: what the middle wallpaper is, and what can be
// done with it (heart, Fit, Keep, Set). It only shows things and reports
// clicks; the window acts on them.
ModeFrame {
    id: root
    role: "panel"

    // The middle wallpaper ({ path, name, size, kind }) or null.
    property var item: null
    // "3840×2160", or "" until the backdrop has loaded it.
    property string resolution
    property int position: 0
    property int count: 0
    property bool favourite: false
    property string fit: "fill"
    property bool fitOpen: false
    property bool keepOpen: false
    property bool busy: false
    // The Fit button, for placing its menu.
    readonly property Item fitAnchor: fitButton
    readonly property Item keepAnchor: keepButton

    signal heartClicked
    signal fitClicked
    signal keepClicked
    signal setClicked

    readonly property var fitNames: ({ fill: "Fill", fit: "Fit", stretch: "Stretch", center: "Center" })

    implicitWidth: row.implicitWidth + 16
    implicitHeight: 50
    radius: height / 2
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.82)
    borderWidth: 1
    borderColor: Qt.rgba(1, 1, 1, 0.08)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        // Name over its details.
        Column {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 12
            rightPadding: 10
            width: 300

            Text {
                width: parent.width - parent.leftPadding - parent.rightPadding
                text: root.item ? root.item.name : ""
                elide: Text.ElideMiddle
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
                font.weight: Font.DemiBold
            }

            Text {
                width: parent.width - parent.leftPadding - parent.rightPadding
                text: {
                    if (!root.item)
                        return "";
                    const parts = [];
                    if (root.resolution !== "")
                        parts.push(root.resolution);
                    // GitHub lists no sizes.
                    if (root.item.size > 0)
                        parts.push(U.fileSize(root.item.size));
                    parts.push(root.position + " of " + root.count);
                    return parts.join("  ·  ");
                }
                elide: Text.ElideRight
                color: Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(11)
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 24
            color: Qt.rgba(1, 1, 1, 0.1)
        }

        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            enabled: root.item !== null
            icon: String.fromCodePoint(root.favourite ? 0xF02D1 : 0xF02D5)
            iconLit: root.favourite
            onClicked: root.heartClicked()
        }

        PillButton {
            id: fitButton
            anchors.verticalCenter: parent.verticalCenter
            enabled: root.item !== null
            active: root.fitOpen
            icon: String.fromCodePoint(0xF0293)
            label: root.fitNames[root.fit] + "  " + String.fromCodePoint(0x25B4)
            onClicked: root.fitClicked()
        }

        PillButton {
            id: keepButton
            anchors.verticalCenter: parent.verticalCenter
            enabled: root.item !== null
            active: root.keepOpen
            icon: String.fromCodePoint(0xF01DA)
            label: "Keep"
            onClicked: root.keepClicked()
        }

        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            enabled: root.item !== null && !root.busy
            accent: true
            icon: String.fromCodePoint(0xF012C)
            label: root.busy ? "Setting…" : "Set"
            implicitWidth: 92
            onClicked: root.setClicked()
        }
    }
}

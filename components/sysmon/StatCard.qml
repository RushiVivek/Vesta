import QtQuick
import qs.core

// One card of the Hardware page: a title, the current value large, a detail
// line (in the urgent colour when `hot`), an optional second line, any extra
// content, and a 60-second graph when `history` is given. The graph takes
// whatever height the card is given beyond its text.
ModeFrame {
    id: root
    role: "card"
    borderWidth: 0

    property string title: ""
    property string big: ""
    property string detail: ""
    property bool hot: false
    property string extra: ""
    property var history: null
    // Not `content`: that is ModeFrame's own default property.
    default property alias rows: more.data

    implicitHeight: column.implicitHeight + 36 + (history !== null ? 86 : 0)
    radius: Theme.radius * 2
    color: Theme.surface

    Column {
        id: column
        x: 20
        y: 18
        width: parent.width - 40
        spacing: 4

        Text {
            text: root.title
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            font.weight: Font.DemiBold
            font.letterSpacing: 1
        }
        Text {
            visible: root.big !== ""
            text: root.big
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(30)
            font.weight: Font.DemiBold
        }
        Text {
            visible: root.detail !== ""
            text: root.detail
            color: root.hot ? Theme.urgent : Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
        }
        Text {
            visible: root.extra !== ""
            text: root.extra
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
        }
        Column {
            id: more
            width: parent.width
            spacing: 8
        }
    }

    Graph {
        visible: root.history !== null
        x: 20
        y: column.y + column.height + 16
        width: parent.width - 40
        height: Math.max(70, parent.height - y - 18)
        values: root.history ?? []
    }
}

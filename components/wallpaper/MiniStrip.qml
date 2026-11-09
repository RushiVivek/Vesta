import QtQuick
import qs.core
import qs.services

// A row of small thumbnails of every wallpaper in the list, the current one
// outlined and kept near the middle. A ListView only builds the thumbnails in
// view, so a folder of thousands is as light as a few. Clicking one emits
// `picked`.
ListView {
    id: root

    property var items: []
    property int current: 0
    signal picked(int index)

    readonly property int thumbW: 56
    readonly property int thumbH: 34

    implicitHeight: thumbH + 12
    orientation: ListView.Horizontal
    spacing: 6
    clip: true
    model: items.length
    boundsBehavior: Flickable.StopAtBounds
    // Keeps the current one centred, except at the ends of the list.
    highlightRangeMode: ListView.StrictlyEnforceRange
    preferredHighlightBegin: width / 2 - thumbW / 2
    preferredHighlightEnd: width / 2 + thumbW / 2
    highlightMoveDuration: Settings.reduceMotion ? 0 : 260 / Settings.motionSpeed
    currentIndex: current
    // The list leads; a flick doesn't change the wallpaper.
    interactive: false
    cacheBuffer: 0

    delegate: Item {
        id: cell
        required property int index
        readonly property var it: root.items[index] ?? null
        readonly property bool on: index === root.current
        width: root.thumbW
        height: root.height

        Picture {
            id: picture
            path: cell.it ? cell.it.path : ""
        }

        Rectangle {
            anchors.centerIn: parent
            width: root.thumbW
            height: root.thumbH
            radius: Theme.corner(6)
            color: Theme.surface
            clip: true
            opacity: cell.on ? 1 : 0.7
            scale: cell.on ? 1.1 : 1

            Image {
                anchors.fill: parent
                source: picture.url
                sourceSize.width: 96
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: root.thumbW * (cell.on ? 1.1 : 1)
            height: root.thumbH * (cell.on ? 1.1 : 1)
            radius: 6
            color: "transparent"
            border.width: cell.on ? 2 : 0
            border.color: Theme.accent
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.picked(cell.index)
        }
    }
}

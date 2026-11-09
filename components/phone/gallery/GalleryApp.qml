import QtQuick
import qs.core
import qs.services

// The Gallery: screenshots and recordings, newest first, three to a row.
// Tap one (or pick it with the arrows and press Enter) to see it big.
Item {
    id: root

    readonly property bool viewing: PhonePanel.sub === "view" && Gallery.viewing !== ""
    property int pick: 0

    readonly property string keyHints: viewing ? "←→ next · C copy · O open · Del trash · Esc back"
        : "Arrows pick · Enter view"

    Component.onCompleted: {
        Gallery.wantedBy++;
        Gallery.refresh();
    }
    Component.onDestruction: Gallery.wantedBy--

    function view(path: string) {
        Gallery.viewing = path;
        PhonePanel.enter("view");
    }

    function handleKey(event: var): bool {
        if (viewing)
            return viewer.item?.handleKey(event) ?? false;
        const n = Gallery.items.length;
        const step = ({ [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -3, [Qt.Key_Down]: 3 })[event.key];
        if (step !== undefined && n > 0) {
            pick = Math.max(0, Math.min(n - 1, pick + step));
            grid.positionViewAtIndex(pick, GridView.Contain);
            return true;
        }
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && n > 0) {
            view(Gallery.items[Math.min(pick, n - 1)].path);
            return true;
        }
        return false;
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.5)
    }

    Text {
        anchors.centerIn: parent
        visible: Gallery.items.length === 0 && !root.viewing
        text: "No screenshots or recordings yet"
        color: Qt.rgba(1, 1, 1, 0.6)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(15)
    }

    GridView {
        id: grid
        anchors.fill: parent
        anchors.margins: 12
        visible: !root.viewing
        clip: true
        cellWidth: width / 3
        cellHeight: cellWidth
        model: Gallery.items

        delegate: Item {
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                radius: 10
                clip: true
                color: Qt.rgba(1, 1, 1, 0.08)

                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 240
                    source: Gallery.thumb(modelData)
                }
                Text {
                    anchors.centerIn: parent
                    visible: modelData.video
                    text: String.fromCodePoint(0xF040A) // play
                    color: "white"
                    style: Text.Outline
                    styleColor: Qt.rgba(0, 0, 0, 0.5)
                    font.family: Theme.iconFont
                    font.pixelSize: 30
                }
                // The picked tile: an accent frame over the picture.
                Rectangle {
                    anchors.fill: parent
                    visible: index === root.pick
                    radius: parent.radius
                    color: Qt.rgba(1, 1, 1, 0.12)
                    border.width: 3
                    border.color: Theme.accent
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.pick = index;
                        root.view(modelData.path);
                    }
                }
            }
        }
    }

    Loader {
        id: viewer
        anchors.fill: parent
        active: root.viewing
        sourceComponent: GalleryView {}
    }
}

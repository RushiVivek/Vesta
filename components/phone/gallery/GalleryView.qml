import QtQuick
import qs.core
import qs.services
import "../common"

// One screenshot or recording, big: its name and date, and Copy, Open and
// Delete (tapped twice; it goes to the trash). ←/→ step through the rest.
// A recording shows its first frame; tap it to play it in your video app.
Item {
    id: root

    readonly property int index: Gallery.items.findIndex(i => i.path === Gallery.viewing)
    readonly property var item: index >= 0 ? Gallery.items[index] : null
    property bool confirm: false

    onItemChanged: confirm = false

    function step(by: int) {
        const i = index + by;
        if (i >= 0 && i < Gallery.items.length)
            Gallery.viewing = Gallery.items[i].path;
    }

    function remove() {
        if (!item)
            return;
        if (!confirm) {
            confirm = true;
            return;
        }
        const path = item.path;
        PhonePanel.back();
        Gallery.trash(path);
    }

    function handleKey(event: var): bool {
        if (!item)
            return false;
        if (event.key !== Qt.Key_Delete)
            confirm = false;
        switch (event.key) {
        case Qt.Key_Left:
            step(-1);
            return true;
        case Qt.Key_Right:
            step(1);
            return true;
        case Qt.Key_C:
            Gallery.copy(item.path);
            return true;
        case Qt.Key_O:
            Gallery.open(item.path);
            return true;
        case Qt.Key_Delete:
            remove();
            return true;
        }
        return false;
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.85)
    }

    Image {
        id: picture
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: info.top
        anchors.margins: 12
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        sourceSize.width: 1200
        source: root.item ? Gallery.thumb(root.item) : ""

        Text {
            anchors.centerIn: parent
            visible: !!root.item?.video
            text: String.fromCodePoint(0xF040A)
            color: "white"
            style: Text.Outline
            styleColor: Qt.rgba(0, 0, 0, 0.5)
            font.family: Theme.iconFont
            font.pixelSize: 48
        }
        MouseArea {
            anchors.fill: parent
            enabled: !!root.item?.video
            cursorShape: Qt.PointingHandCursor
            onClicked: Gallery.open(root.item.path)
        }
    }

    Column {
        id: info
        anchors.bottom: buttons.top
        anchors.bottomMargin: 12
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16
        spacing: 2

        Text {
            width: parent.width
            text: root.item ? root.item.path.slice(root.item.path.lastIndexOf("/") + 1) : ""
            textFormat: Text.PlainText
            elide: Text.ElideMiddle
            horizontalAlignment: Text.AlignHCenter
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
        }
        Text {
            width: parent.width
            text: root.item ? Qt.formatDateTime(new Date(root.item.mtime * 1000), "d MMM yyyy, " + (Settings.clock24h ? "HH:mm" : "h:mm AP")) : ""
            horizontalAlignment: Text.AlignHCenter
            color: Qt.rgba(1, 1, 1, 0.6)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
        }
    }

    Row {
        id: buttons
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8

        PillButton {
            text: "Copy"
            onClicked: Gallery.copy(root.item.path)
        }
        PillButton {
            text: "Open"
            onClicked: Gallery.open(root.item.path)
        }
        PillButton {
            danger: root.confirm
            text: root.confirm ? "Tap again to move it to the trash" : "Delete"
            onClicked: root.remove()
        }
    }
}

import QtQuick
import qs.core

// A page of the window: a title, then whatever is put inside, scrolling when
// it doesn't fit. Scrolls to keep the control Tab reached in sight.
Item {
    id: root

    property string title
    default property alias content: column.data

    // The control with the keyboard, shown with the most of what goes with
    // it that fits: a whole open list, not just its filter field.
    readonly property Item focused: Window.activeFocusItem
    function reveal() {
        let show = null;
        let p = focused;
        for (; p && p !== column; p = p.parent) {
            if (!show || p.height <= flick.height)
                show = p;
        }
        // Not on this page (the sidebar has it).
        if (p !== column || !show)
            return;
        const top = show.mapToItem(column, 0, 0).y;
        if (top < flick.contentY)
            flick.contentY = Math.max(0, top - 4);
        else if (top + show.height > flick.contentY + flick.height)
            flick.contentY = Math.min(top + show.height + 4 - flick.height, Math.max(0, flick.contentHeight - flick.height));
    }
    onFocusedChanged: reveal()

    Text {
        id: heading
        text: root.title
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: 18
        font.weight: Font.DemiBold
    }

    Flickable {
        id: flick
        anchors.top: heading.bottom
        anchors.topMargin: Theme.spacing
        anchors.bottom: parent.bottom
        width: parent.width
        contentHeight: column.implicitHeight + 4
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        // An opened list or new weather results: still in sight.
        onContentHeightChanged: Qt.callLater(root.reveal)

        // Inset so the focus ring round a control at the edge isn't clipped.
        Column {
            id: column
            x: 4
            width: parent.width - 8
            spacing: 2
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.core

// One notification drawn as a card: icon, heading, body. Used for popups
// (a live notification) and in the history panel (a saved entry); both have
// appIcon, image, appName, summary and body. The mode draws it (its
// `bubble` frame: Normal a card, Spider-Man a speech bubble), and the text
// takes the colours the frame says read on it.
ModeFrame {
    id: root

    role: "bubble"
    urgent: entry?.urgency === 2

    required property var entry
    // History shows how long ago it arrived; popups don't need to.
    property bool showAge: false
    // Room kept free at the top right (the history's × button sits there).
    property int headerInset: 0
    // Room kept free down each side (a mode's figure clinging there), so
    // the text wraps short of it.
    property int insetLeft: 0
    property int insetRight: 0

    width: 380
    // A bubble's tail needs room under the text (extraHeight).
    implicitHeight: content.implicitHeight + 24 + extraHeight
    radius: Theme.radius
    color: Theme.surface
    borderWidth: 1
    borderColor: urgent ? Theme.urgent : Theme.overlay

    // A picture sent with the notification wins (chat avatar, album art);
    // otherwise the app's icon from the icon theme, or nothing.
    // `entry?.`: a popup's notification is destroyed a moment before its
    // card, so the entry can briefly be null.
    // A bare path must become a file:// URL: IconImage reads it as a path
    // inside Quickshell's own resources otherwise (kitty's icon never loaded).
    readonly property string iconSource: {
        const fileUrl = path => path.startsWith("/") ? "file://" + path : path;
        const image = entry?.image ?? "";
        if (image !== "")
            return fileUrl(image);
        const icon = entry?.appIcon ?? "";
        if (icon.startsWith("/") || icon.startsWith("file:"))
            return fileUrl(icon);
        return icon !== "" ? Quickshell.iconPath(icon, true) : "";
    }

    function age(time: real): string {
        const minutes = Math.floor((Date.now() - time) / 60000);
        if (minutes < 1)
            return "now";
        if (minutes < 60)
            return minutes + "m";
        if (minutes < 24 * 60)
            return Math.floor(minutes / 60) + "h";
        return Qt.formatDate(new Date(time), "d MMM");
    }

    Row {
        id: content
        x: 12 + root.insetLeft
        y: 12
        width: parent.width - 24 - root.insetLeft - root.insetRight
        spacing: 12

        IconImage {
            visible: root.iconSource !== ""
            implicitSize: 32
            source: root.iconSource
        }

        Column {
            width: parent.width - (root.iconSource !== "" ? 44 : 0)
            spacing: 2

            Row {
                width: parent.width - root.headerInset
                spacing: 6

                Text {
                    width: parent.width - (age.visible ? age.width + 6 : 0)
                    text: root.entry?.summary || root.entry?.appName || ""
                    // A heading: the mode's lettering, in the frame's heading
                    // colour (Normal: Inter DemiBold, the text colour).
                    color: root.heading
                    font.family: Theme.titleFont
                    font.pixelSize: Math.round(13 * Theme.titleScale)
                    font.weight: Theme.titleWeight
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
                Text {
                    id: age
                    visible: root.showAge
                    text: root.showAge ? root.age(root.entry?.time ?? 0) : ""
                    color: root.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(11)
                }
            }

            Text {
                visible: text !== ""
                width: parent.width
                text: root.entry?.body ?? ""
                color: root.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                // Apps may send simple markup (<b>, <i>, links).
                textFormat: Text.StyledText
            }
        }
    }
}

import QtQuick
import qs.core
import qs.services

// Nearby Wi-Fi networks. Scanning runs only while this page exists.
//
// Every scan builds a new list, which rebuilds every row; so which row is
// open for a password, and what's been typed, live here (keyed by network
// name) instead of in the rows, or a refresh would wipe them mid-typing.
ListPage {
    id: root

    title: "Wi-Fi"

    property string expanded: ""
    property string draft: ""
    // The network whose last attempt failed, to say so on its row.
    property string failedName: ""

    Component.onCompleted: Network.scanning = true
    Component.onDestruction: Network.scanning = false

    Connections {
        target: Network
        function onFailed(name) {
            root.failedName = name;
        }
    }

    Column {
        width: parent.width
        spacing: 2

        Text {
            visible: Network.networks.length === 0
            text: Network.wifiOn ? "Looking for networks…" : "Wi-Fi is off"
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: 12
            topPadding: 6
            bottomPadding: 6
        }

        Repeater {
            model: Network.networks

            WifiRow {
                required property var modelData
                width: parent.width
                net: modelData
                expanded: root.expanded === modelData.name
                draft: root.draft
                failed: root.failedName === modelData.name
                onActivated: {
                    root.failedName = "";
                    if (modelData.connected)
                        return;
                    if (modelData.known || !modelData.secure) {
                        Network.join(modelData, "");
                        return;
                    }
                    if (root.expanded !== modelData.name) {
                        root.expanded = modelData.name;
                        root.draft = "";
                    }
                }
                onDraftEdited: text => {
                    root.draft = text;
                    root.failedName = "";
                }
                onSubmitted: {
                    root.failedName = "";
                    Network.join(modelData, root.draft);
                }
                onForgotten: Network.forget(modelData)
            }
        }
    }
}

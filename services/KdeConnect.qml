pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/kdeconnect.js" as K

// The phone paired through KDE Connect, for the phone's Phone app: its
// name, battery, ringing it and sending it files. Read when the phone opens
// and every 30 s while the app is on screen (`wanted`); nothing runs
// otherwise. Without kdeconnect-cli, `installed` is false and nothing runs
// at all.
Singleton {
    id: root

    property bool installed: false
    // How many screens show the Phone app (each adds 1 while it's up).
    property int wantedBy: 0
    readonly property bool wanted: wantedBy > 0
    // Paired and reachable devices: [{ id, name }].
    property var devices: []
    readonly property var device: devices[0] ?? null
    readonly property bool available: installed && device !== null
    // { charge, charging } or null when unknown.
    property var battery: null

    function refresh() {
        if (!installed || list.running)
            return;
        list.running = true;
    }

    function ring() {
        if (device)
            Quickshell.execDetached(["kdeconnect-cli", "-d", device.id, "--ring"]);
    }

    // Asks for files (zenity), then sends each one. The phone lets go of
    // the keyboard first so the file picker can have it.
    function sendFiles() {
        if (!device || picker.running)
            return;
        PhonePanel.close();
        picker.target = device.id;
        picker.running = true;
    }

    function openSettings() {
        Quickshell.execDetached(["kdeconnect-app"]);
    }

    // Read again each time the phone comes up.
    readonly property bool phoneUp: PhonePanel.centre || PhonePanel.docked
    onPhoneUpChanged: if (phoneUp)
        refresh()

    Timer {
        interval: 30000
        repeat: true
        running: root.wanted && root.installed
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v kdeconnect-cli"]
        onExited: code => {
            root.installed = code === 0;
            if (root.installed && root.phoneUp)
                root.refresh();
        }
    }

    Process {
        id: list
        command: ["kdeconnect-cli", "-a", "--id-name-only"]
        stdout: StdioCollector {
            id: listOut
        }
        onExited: code => {
            root.devices = code === 0 ? K.parseDevices(listOut.text) : [];
            if (root.device) {
                battery.command = ["busctl", "--user", "get-property", "org.kde.kdeconnect",
                    "/modules/kdeconnect/devices/" + root.device.id + "/battery",
                    "org.kde.kdeconnect.device.battery", "charge", "isCharging"];
                battery.running = true;
            } else {
                root.battery = null;
            }
        }
    }

    Process {
        id: battery
        stdout: StdioCollector {
            id: batteryOut
        }
        onExited: code => root.battery = code === 0 ? K.parseBattery(batteryOut.text) : null
    }

    Process {
        id: picker
        property string target: ""
        command: ["zenity", "--file-selection", "--multiple", "--separator=\n", "--title=Send to your phone"]
        stdout: StdioCollector {
            id: pickerOut
        }
        onExited: code => {
            if (code !== 0)
                return;
            for (const path of pickerOut.text.split("\n"))
                if (path.startsWith("/"))
                    Quickshell.execDetached(["kdeconnect-cli", "-d", picker.target, "--share", path]);
        }
    }
}

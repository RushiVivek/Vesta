import QtQuick
import qs.core
import qs.services

// CPU, memory and temperature at a glance. With the system monitor
// installed, a click closes quick settings and opens it.
Text {
    id: root

    readonly property string cpu: SysStats.cpu < 0 ? "–" : Math.round(SysStats.cpu * 100) + " %"
    readonly property string temp: SysStats.temp < 0 ? "–" : SysStats.temp + " °C"
    readonly property bool hasSysmon: Registry.components.indexOf("sysmon") !== -1

    text: "CPU " + cpu + "  ·  " + (SysStats.memory || "–") + "  ·  " + temp
    color: mouse.containsMouse ? Theme.text : Theme.subtext
    font.family: Theme.fontFamily
    font.pixelSize: Theme.body(12)

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.hasSysmon
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            QuickSettings.close();
            SysmonPanel.show();
        }
    }
}

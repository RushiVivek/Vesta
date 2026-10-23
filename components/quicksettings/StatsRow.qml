import QtQuick
import qs.core
import qs.services

// CPU, memory and temperature at a glance. It will open the system monitor
// once that exists; until then it's only something to read.
Text {
    readonly property string cpu: SysStats.cpu < 0 ? "–" : Math.round(SysStats.cpu * 100) + " %"
    readonly property string temp: SysStats.temp < 0 ? "–" : SysStats.temp + " °C"

    text: "CPU " + cpu + "  ·  " + (SysStats.memory || "–") + "  ·  " + temp
    color: Theme.subtext
    font.family: Theme.fontFamily
    font.pixelSize: 12
}

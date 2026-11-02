import QtQuick
import qs.core
import qs.services
import "../../services/lib/hardware.js" as H
import "../../services/lib/sysstats.js" as S

// The Hardware page: CPU, GPU, memory and disk cards in two columns (one on
// a narrow screen), each with its reading now and the last 60 seconds. The
// GPU card says "Asleep" rather than waking the card; it's left out when
// there's no NVIDIA card. Missing readings show "–".
Flickable {
    id: root

    property bool shown: false

    readonly property int columns: width < 700 ? 1 : 2
    readonly property real cardWidth: (width - (columns - 1) * 16) / columns
    readonly property var gpu: Hardware.gpu

    function pct(v) {
        return v < 0 ? "–" : Math.round(v * 100) + " %";
    }
    function deg(v) {
        return v < 0 ? "–" : v + " °C";
    }
    function gb(kb) {
        return (kb / 1048576).toFixed(1);
    }

    Binding {
        target: Hardware
        property: "wanted"
        value: root.shown
    }

    contentHeight: grid.implicitHeight + 24
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Grid {
        id: grid
        y: 12
        width: root.width
        columns: root.columns
        spacing: 16

        StatCard {
            width: root.cardWidth
            title: "CPU"
            big: root.pct(Hardware.cpu)
            detail: root.deg(Hardware.cpuTemp) + "  ·  " + (Hardware.cpuMhz < 0 ? "–" : (Hardware.cpuMhz / 1000).toFixed(1) + " GHz")
            hot: H.isHot("cpu", Hardware.cpuTemp)
            extra: Hardware.fans.length > 0 ? "Fans " + Hardware.fans.join(" · ") + " rpm" : ""
            history: Hardware.history.cpu
        }

        StatCard {
            visible: root.gpu.state !== "none"
            width: root.cardWidth
            title: "GPU"
            big: root.gpu.state === "asleep" ? "Asleep" : root.pct(root.gpu.util < 0 ? -1 : root.gpu.util / 100)
            detail: root.gpu.state === "asleep" ? "Not woken to read it"
                : root.deg(root.gpu.temp) + "  ·  " + (root.gpu.vramTotalMb < 0 ? "–"
                    : (root.gpu.vramUsedMb / 1024).toFixed(1) + " / " + (root.gpu.vramTotalMb / 1024).toFixed(1) + " GB VRAM")
            hot: root.gpu.state === "awake" && H.isHot("gpu", root.gpu.temp)
            history: Hardware.history.gpu
        }

        StatCard {
            width: root.cardWidth
            title: "MEMORY"
            big: Hardware.mem ? S.memLabel(Hardware.mem.usedKb, Hardware.mem.totalKb) : "–"
            detail: Hardware.swap && Hardware.swap.totalKb > 0 ? "Swap " + S.memLabel(Hardware.swap.usedKb, Hardware.swap.totalKb) : ""
            history: Hardware.history.mem
        }

        StatCard {
            width: root.cardWidth
            title: "DISKS"

            Repeater {
                model: Hardware.disks

                Column {
                    required property var modelData
                    width: parent.width
                    spacing: 4

                    Item {
                        width: parent.width
                        height: label.implicitHeight
                        Text {
                            id: label
                            text: parent.parent.modelData.mount
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                        }
                        Text {
                            anchors.right: parent.right
                            text: root.gb(parent.parent.modelData.usedKb) + " / " + root.gb(parent.parent.modelData.totalKb) + " GB"
                            color: Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                        }
                    }
                    Rectangle {
                        width: parent.width
                        height: 6
                        radius: 3
                        color: Theme.overlay
                        Rectangle {
                            width: parent.width * Math.min(1, parent.parent.modelData.usedKb / Math.max(1, parent.parent.modelData.totalKb))
                            height: parent.height
                            radius: 3
                            color: Theme.accent
                        }
                    }
                }
            }

            Text {
                text: "NVMe " + root.deg(Hardware.nvmeTemp)
                color: H.isHot("nvme", Hardware.nvmeTemp) ? Theme.urgent : Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }
        }
    }
}

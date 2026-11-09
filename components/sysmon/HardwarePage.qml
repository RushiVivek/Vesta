import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import "../../services/lib/hardware.js" as H
import "../../services/lib/sysstats.js" as S

// The Hardware page: CPU, GPU, memory and disk cards sharing the whole page
// in two columns (a last odd card spans both; one scrolling column on a
// narrow screen), each with its reading now and the last 60 seconds. The
// GPU card says "Asleep" rather than waking the card; it's left out when
// there's no NVIDIA card. Missing readings show "–".
Flickable {
    id: root

    property bool shown: false

    readonly property int columns: width < 700 ? 1 : 2
    readonly property var gpu: Hardware.gpu
    readonly property bool hasGpu: gpu.state !== "none"
    // The disks card is last: it spans both columns when the count is odd.
    readonly property bool spanLast: columns === 2 && !hasGpu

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

    // Two columns fill the page; one column is as tall as it needs and scrolls.
    contentHeight: columns === 1 ? grid.implicitHeight + 24 : height
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    GridLayout {
        id: grid
        y: 12
        width: root.width
        height: root.columns === 1 ? implicitHeight : root.height - 12
        columns: root.columns
        rowSpacing: 16
        columnSpacing: 16

        StatCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: root.columns === 1 ? -1 : 1
            Layout.minimumHeight: implicitHeight
            title: "CPU"
            big: root.pct(Hardware.cpu)
            detail: root.deg(Hardware.cpuTemp) + "  ·  " + (Hardware.cpuMhz < 0 ? "–" : (Hardware.cpuMhz / 1000).toFixed(1) + " GHz")
            hot: H.isHot("cpu", Hardware.cpuTemp)
            extra: Hardware.fans.length > 0 ? "Fans " + Hardware.fans.join(" · ") + " rpm" : ""
            history: Hardware.history.cpu
        }

        StatCard {
            visible: root.hasGpu
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: root.columns === 1 ? -1 : 1
            Layout.minimumHeight: implicitHeight
            title: "GPU"
            big: root.gpu.state === "asleep" ? "Asleep" : root.pct(root.gpu.util < 0 ? -1 : root.gpu.util / 100)
            detail: root.gpu.state === "asleep" ? "Not woken to read it"
                : root.deg(root.gpu.temp) + "  ·  " + (root.gpu.vramTotalMb < 0 ? "–"
                    : (root.gpu.vramUsedMb / 1024).toFixed(1) + " / " + (root.gpu.vramTotalMb / 1024).toFixed(1) + " GB VRAM")
            hot: root.gpu.state === "awake" && H.isHot("gpu", root.gpu.temp)
            history: Hardware.history.gpu
        }

        StatCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: root.columns === 1 ? -1 : 1
            Layout.minimumHeight: implicitHeight
            title: "MEMORY"
            big: Hardware.mem ? S.memLabel(Hardware.mem.usedKb, Hardware.mem.totalKb) : "–"
            detail: Hardware.swap && Hardware.swap.totalKb > 0 ? "Swap " + S.memLabel(Hardware.swap.usedKb, Hardware.swap.totalKb) : ""
            history: Hardware.history.mem
        }

        StatCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: root.columns === 1 ? -1 : 1
            Layout.minimumHeight: implicitHeight
            title: "DISKS"
            Layout.columnSpan: root.spanLast ? 2 : 1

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
                            font.pixelSize: Theme.body(14)
                        }
                        Text {
                            anchors.right: parent.right
                            text: root.gb(parent.parent.modelData.usedKb) + " / " + root.gb(parent.parent.modelData.totalKb) + " GB"
                            color: Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.body(13)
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
                            radius: Theme.corner(3)
                            color: Theme.accent
                        }
                    }
                }
            }

            Text {
                text: "NVMe " + root.deg(Hardware.nvmeTemp)
                color: H.isHot("nvme", Hardware.nvmeTemp) ? Theme.urgent : Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
            }
        }
    }
}

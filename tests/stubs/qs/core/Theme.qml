pragma Singleton
import QtQuick

QtObject {
    readonly property color base: "#0f1a33"
    readonly property color surface: "#1c3f94"
    readonly property color overlay: "#2a4fae"
    readonly property color text: "#f2f2f2"
    readonly property color subtext: "#c9cfdf"
    readonly property color accent: "#c8102e"
    readonly property color onAccent: Qt.color("#ffffff") // a literal on an on* name reads as a handler
    readonly property color urgent: "#ff5a3c"
    readonly property color ink: "#0b0b0f"
    readonly property color highlight: "#ffd23f"
    readonly property string fontFamily: "Inter"
    readonly property string titleFont: "Inter"
    readonly property int titleWeight: Font.DemiBold
    readonly property int radius: 10
    readonly property int spacing: 8
    readonly property int barHeight: 36
}

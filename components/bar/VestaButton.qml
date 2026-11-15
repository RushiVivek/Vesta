import QtQuick
import QtQuick.Shapes
import qs.core
import qs.services

// Vesta's icon (a V holding a flame), or the mode's own. Clicking it opens the app grid, like a
// start button.
//
// Colour: with colours taken from the wallpaper (or a mode's own colours) it
// takes the accent, so it always matches. With a fixed palette like Nord it
// stays flame orange.
//
// Only built when the launcher component is installed; without it the click
// would do nothing.
Loader {
    active: Registry.components.indexOf("launcher") !== -1

    sourceComponent: Item {
        id: button

        readonly property int size: 18
        // The same path as docs/vesta.svg; change both together.
        readonly property string vesta: "M12 22.5L3.5 3C6 4.5 8 7 8.8 9.6L9.04 10.14Q8.97 10.4 8.94 10.64Q8.5 13.98 11.23 15.07L12 16.8L12.78 15.03Q13.85 14.49 14.37 13.2Q15.06 11.79 15.16 9.7L15.2 9.6C16 7 18 4.5 20.5 3ZM12 14.4C10.23 13.88 9.61 12.32 9.82 10.76C9.97 9.51 10.75 8.58 11.17 7.64C11.38 8.37 11.69 8.78 12.1 8.99C11.79 7.33 12.31 5.56 13.46 4C13.56 5.87 14.29 7.12 14.29 8.99C14.29 10.24 14.08 11.8 13.56 12.84C13.2 13.78 12.68 14.19 12 14.4ZM12 13.57C12.83 13.41 13.35 12.63 13.46 11.59C13.56 10.66 13.35 9.82 13.04 8.89C12.62 9.41 12.42 10.14 12.47 10.81C12.16 10.71 11.9 10.4 11.79 9.82C11.48 10.4 11.01 10.92 10.91 11.59C10.75 12.42 11.12 13.26 12 13.57Z"
        readonly property bool fixedPalette: Mode.colors === null && Settings.normalPalette !== "wallpaper"

        implicitWidth: size
        implicitHeight: size

        // A soft backing while the pointer is over it. Nothing marks the grid
        // being open: the grid covers the whole screen, bar included, and any
        // click on it closes it.
        Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            radius: Theme.radius
            color: Theme.surface
            opacity: mouse.containsMouse ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 120
                }
            }
        }

        // Drawn in a 24 x 24 box, scaled to `size`. A mode may bring its own
        // icon (style.vestaIcon): layers drawn in order, each an SVG path in
        // the same box with its own fill, or a stroke and its width.
        readonly property var layers: Mode.style("vestaIcon") ?? [{ path: vesta, fill: fixedPalette ? "#ff8c42" : BarColors.emphasis }]

        Repeater {
            model: button.layers

            Shape {
                id: layer
                required property var modelData
                width: 24
                height: 24
                scale: button.size / 24
                transformOrigin: Item.TopLeft
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: layer.modelData.fill ?? "transparent"
                    strokeColor: layer.modelData.stroke ?? "transparent"
                    strokeWidth: layer.modelData.stroke ? (layer.modelData.width ?? 1) : -1

                    PathSvg {
                        path: layer.modelData.path
                    }
                }
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: LauncherPanel.toggle("grid")
        }
    }
}

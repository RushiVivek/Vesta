import QtQuick
import QtQuick.Shapes
import qs.core
import "lib/skyline.js" as K

// The skyline's backdrop: a dusk sky with the comic dots, a far city
// silhouette on the horizon, and the street below the ground line.
Item {
    id: root

    // The ground line (window px): where the buildings stand.
    property real ground: height * 0.92

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#22163f" }
            GradientStop { position: 0.65; color: "#c84a3a" }
            GradientStop { position: 1; color: "#f2a65a" }
        }
    }

    Halftone {
        anchors.fill: parent
        strength: 0.1
    }

    // The far skyline: flat steps of rooftops, the same every time.
    Shape {
        anchors.fill: parent
        opacity: 0.7
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "#3a2350"
            strokeColor: "transparent"
            startX: 0
            startY: root.ground

            PathPolyline {
                path: {
                    const pts = [Qt.point(0, root.ground)];
                    const step = root.width / 24;
                    for (let i = 0; i < 24; i++) {
                        const top = root.ground - root.height * (0.12 + 0.2 * K.frac(i + 1, 7));
                        pts.push(Qt.point(i * step, top), Qt.point((i + 1) * step, top));
                    }
                    pts.push(Qt.point(root.width, root.ground));
                    return pts;
                }
            }
        }
    }

    // The street.
    Rectangle {
        y: root.ground
        width: root.width
        height: root.height - root.ground
        color: "#14101f"
    }
    Rectangle {
        y: root.ground - 1.5
        width: root.width
        height: 3
        color: Theme.ink
    }
}

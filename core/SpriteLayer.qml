import QtQuick

// Draws one pose (see SpriteMove): its webs, splats, the figure and a comic
// word. Shared by every sprite animation (SpriteSwitch, SpriteChoreography);
// the frames come from the mode's built figures (`packDir`, `packMeta`).
// Without them only the webs are drawn, with `fallbackStrip`.
Item {
    id: root

    property var pose: null
    property string packDir: ""
    property var packMeta: null
    property real pixel: 1
    // 1 = facing right, -1 = mirrored.
    property int face: 1
    property url fallbackStrip

    function url(name: string): string {
        return name && packDir !== "" ? "file://" + packDir + "/" + name + ".png" : "";
    }

    function metric(name: string): var {
        return packMeta?.frames?.[name] ?? { w: 24, h: 48, hx: 12, hy: 0 };
    }

    Repeater {
        model: root.pose?.lines ?? []
        SpriteStrip {
            required property var modelData
            visible: (modelData?.alpha ?? 0) > 0
            opacity: modelData?.alpha ?? 0
            from: Qt.point(modelData.from.x, modelData.from.y)
            to: Qt.point(modelData.to.x, modelData.to.y)
            source: root.packMeta ? root.url(root.packMeta.web) : root.fallbackStrip
            pixel: root.pixel
        }
    }

    Repeater {
        model: root.packMeta ? (root.pose?.splats ?? []) : []
        Image {
            required property var modelData
            source: root.url(modelData.name)
            width: sourceSize.width * root.pixel
            height: sourceSize.height * root.pixel
            x: modelData.x - width / 2
            y: modelData.y - height / 2
            rotation: (modelData.angle ?? 0) * 180 / Math.PI
            opacity: modelData.alpha ?? 1
            smooth: false
        }
    }

    SpriteFigure {
        pose: root.pose
        source: root.url(root.pose?.role ?? "")
        metric: root.pose ? root.metric(root.pose.role) : null
        pixel: root.pixel
        face: root.face
    }

    // A comic sound-effect word (THWIP!), popping in and fading.
    Item {
        readonly property var word: root.pose?.word ?? null
        readonly property real t: word?.t ?? 1
        visible: word !== null && t > 0 && t < 1
        x: word?.x ?? 0
        y: word?.y ?? 0
        opacity: 1 - Math.max(0, t - 0.6) / 0.4
        scale: t < 0.3 ? 0.6 + t / 0.3 * 0.55 : 1.15 - Math.min(1, (t - 0.3) / 0.2) * 0.15
        rotation: -8 * root.face

        Text {
            x: -implicitWidth / 2 + 3
            y: -implicitHeight / 2 + 3
            text: parent.word?.text ?? ""
            font.family: Theme.titleFont
            font.pixelSize: Math.round(40 * (Theme.titleScale || 1))
            color: Theme.ink
        }
        Text {
            x: -implicitWidth / 2
            y: -implicitHeight / 2
            text: parent.word?.text ?? ""
            font.family: Theme.titleFont
            font.pixelSize: Math.round(40 * (Theme.titleScale || 1))
            color: "#f2f2f2"
            style: Text.Outline
            styleColor: Theme.ink
        }
    }
}

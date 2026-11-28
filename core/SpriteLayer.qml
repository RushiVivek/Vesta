import QtQuick
import qs.core // explicit: tests swap in stand-in singletons (tests/stubs)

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
    // Where the figure and word are drawn: here, or an item at this one's
    // origin elsewhere in the stack (see SpriteChoreography.figureZ).
    property Item figureParent: root
    readonly property Item figureItem: figure

    function url(name: string): string {
        return name && packDir !== "" ? "file://" + packDir + "/" + name + ".png" : "";
    }

    function metric(name: string): var {
        return packMeta?.frames?.[name] ?? { w: 24, h: 48, hx: 12, hy: 0 };
    }

    // The models are counts, not the pose's arrays: a new array every frame
    // would rebuild every web; this way the items stay and just move.
    function lineAt(i: int): Item {
        return lines.itemAt(i);
    }

    Repeater {
        id: lines
        model: root.pose?.lines?.length ?? 0
        SpriteStrip {
            required property int index
            readonly property var line: root.pose?.lines?.[index] ?? null
            visible: (line?.alpha ?? 0) > 0
            opacity: line?.alpha ?? 0
            from: line ? Qt.point(line.from.x, line.from.y) : Qt.point(0, 0)
            to: line ? Qt.point(line.to.x, line.to.y) : Qt.point(0, 0)
            source: root.packMeta ? root.url(root.packMeta.web) : root.fallbackStrip
            pixel: root.pixel
        }
    }

    Repeater {
        model: root.packMeta ? (root.pose?.splats?.length ?? 0) : 0
        Image {
            required property int index
            readonly property var splat: root.pose?.splats?.[index] ?? null
            visible: splat !== null
            source: root.url(splat?.name ?? "")
            width: sourceSize.width * root.pixel
            height: sourceSize.height * root.pixel
            x: (splat?.x ?? 0) - width / 2
            y: (splat?.y ?? 0) - height / 2
            rotation: (splat?.angle ?? 0) * 180 / Math.PI
            opacity: splat?.alpha ?? 1
            smooth: false
        }
    }

    SpriteFigure {
        id: figure
        parent: root.figureParent ?? root
        pose: root.pose
        source: root.url(root.pose?.role ?? "")
        metric: root.pose ? root.metric(root.pose.role) : null
        pixel: root.pixel
        face: root.face
    }

    // A pose's sound: { name, at, cooldownMs } (Sounds.play), played once
    // for each `at` (the moment it was made, e.g. a web firing), however
    // many frames carry it. A pose without one ends it: a new swing's clock
    // starts at 0 again, so its shot can have the same `at`.
    property real soundAt: -1
    onPoseChanged: {
        const sound = pose?.sound;
        if (!sound)
            soundAt = -1;
        else if (sound.at !== soundAt) {
            soundAt = sound.at;
            Sounds.play(sound.name, sound.cooldownMs);
        }
    }

    // A comic sound-effect word (THWIP!), popping in and fading.
    Item {
        parent: root.figureParent ?? root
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

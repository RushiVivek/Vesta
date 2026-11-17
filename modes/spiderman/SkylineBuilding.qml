import QtQuick
import qs.core
import "lib/skyline.js" as K

// One building of the skyline, drawn as a comic city block: an inked
// facade (its window pattern, colour and roof kit picked by its number, so
// it's the same building every time), shaded on the side away from the
// sunset, a shop front at street level with its number on a sign, and a
// screen bolted to its face (`slot`: where the layout puts the workspace's
// WorkspaceCard). The selected one's screen glows and is ringed in yellow,
// with a ticker of its apps underneath. The half-built one (the spare empty
// workspace) is a steel frame with a crane.
Item {
    id: root

    property int workspace
    // The screen's rect, in this building's coordinates.
    property rect screen
    property bool half: false
    property bool selected: false
    // The selected building's apps, upper-cased and joined.
    property string ticker: ""
    // Holds the screen's card, drawn between the glow and the bezel.
    readonly property alias slot: slot

    readonly property real ink: 3
    // How far the roof kit (water tower, antenna, crane) reaches above the roof.
    readonly property real above: height * 0.6
    readonly property real bezel: Math.max(5, screen.width * 0.025)
    // The shop front at street level.
    readonly property real shopH: Math.max(26, height * 0.07)

    function f(salt: int): real {
        return K.frac(workspace, 40 + salt);
    }

    onWidthChanged: art.requestPaint()
    onHeightChanged: art.requestPaint()
    onWorkspaceChanged: art.requestPaint()
    onHalfChanged: art.requestPaint()
    onScreenChanged: art.requestPaint()
    onSelectedChanged: art.requestPaint()

    // The facade (or the steel frame) and what stands on the roof, in one
    // canvas reaching `above` over the roof.
    Canvas {
        id: art
        x: -root.width * 0.2
        y: -root.above
        width: root.width * 1.4
        height: root.height + root.above
        antialiasing: true

        onPaint: {
            const g = getContext("2d");
            g.reset();
            g.translate(root.width * 0.2, root.above);
            if (root.half)
                root.paintFrame(g);
            else
                root.paintFacade(g);
        }
    }

    function paintFacade(g) {
        const w = width, h = height, ink = root.ink, inkC = String(Theme.ink);
        const bodies = ["#1d2033", "#24203a", "#1a2438", "#2a2236", "#202a33"];
        const body = bodies[Math.floor(f(1) * bodies.length) % bodies.length];
        const shade = w * 0.22;
        const sr = screen, pad = bezel + 8;
        const tickerH = sr.height * 0.2;
        const covered = (x, y, cw, ch) => x + cw > sr.x - pad && x < sr.x + sr.width + pad && y + ch > sr.y - pad - 10 && y < sr.y + sr.height + pad + tickerH;

        // Body, the shaded side, the sunset on the lit edge.
        g.fillStyle = body;
        g.fillRect(0, 0, w, h);
        g.fillStyle = "rgba(0,0,0,0.3)";
        g.fillRect(w - shade, 0, shade, h);
        g.fillStyle = "rgba(242,166,90,0.35)";
        g.fillRect(0, 0, Math.max(3, w * 0.02), h);

        // Windows, in one of three patterns: a grid, tall strips, or ribbons.
        const style = Math.floor(f(2) * 3) % 3;
        const top = h * 0.04 + 10, bottom = h - shopH * 1.6 - 34;
        const lit = id => K.frac(workspace * 997 + id, 9) < 0.38;
        const win = (x, y, cw, ch, id) => {
            if (covered(x, y, cw, ch))
                return;
            const on = lit(id);
            g.fillStyle = on ? (K.frac(workspace * 997 + id, 10) < 0.3 ? "#ffe9a8" : "#ffd23f") : "#2e3150";
            g.fillRect(x, y, cw, ch);
            if (x + cw > w - shade) {
                const from = Math.max(x, w - shade);
                g.fillStyle = "rgba(0,0,0,0.3)";
                g.fillRect(from, y, x + cw - from, ch);
            }
        };
        const mx = w * 0.1;
        let n = 0;
        if (style === 0) {
            const cols = 5 + Math.floor(f(3) * 3), pitch = (w - 2 * mx) / cols;
            const cw = pitch * 0.5, ch = cw * 1.35, rowP = ch * 1.7;
            for (let y = top; y + ch < bottom; y += rowP)
                for (let c = 0; c < cols; c++)
                    win(mx + c * pitch + (pitch - cw) / 2, y, cw, ch, n++);
        } else if (style === 1) {
            const cols = 4 + Math.floor(f(3) * 2), pitch = (w - 2 * mx) / cols;
            const cw = pitch * 0.32, ch = cw * 3.2, rowP = ch * 1.25;
            for (let y = top; y + ch < bottom; y += rowP)
                for (let c = 0; c < cols; c++)
                    win(mx + c * pitch + (pitch - cw) / 2, y, cw, ch, n++);
        } else {
            const ch = Math.max(5, w * 0.035), rowP = ch * 2.6, seg = (w - 2 * mx) / 6;
            for (let y = top; y + ch < bottom; y += rowP)
                for (let c = 0; c < 6; c++)
                    win(mx + c * seg + 1, y, seg - 2, ch, n++);
            // Ledges under the ribbons.
            g.fillStyle = "rgba(0,0,0,0.35)";
            for (let y = top + ch + 2; y < bottom; y += rowP)
                g.fillRect(mx * 0.5, y, w - mx, 2);
        }

        // Shop front: a dark band, a striped awning, lit doors.
        const sy = h - shopH, awH = shopH * 0.35;
        g.fillStyle = "#121220";
        g.fillRect(0, sy, w, shopH);
        const awnings = ["#c8102e", "#1c3f94", "#2f7d4f", "#c8102e"];
        const aw = awnings[Math.floor(f(4) * awnings.length) % awnings.length];
        const stripes = 8, stW = (w - 8) / stripes;
        for (let i = 0; i < stripes; i++) {
            g.fillStyle = i % 2 === 0 ? aw : "#f2f2f2";
            g.fillRect(4 + i * stW, sy - awH, stW, awH);
        }
        g.strokeStyle = inkC;
        g.lineWidth = 2;
        g.strokeRect(4, sy - awH, w - 8, awH);
        g.fillStyle = "rgba(255,210,63,0.55)";
        const doors = 2 + Math.floor(f(5) * 2);
        for (let i = 0; i < doors; i++) {
            const dw = w / (doors * 2.4);
            g.fillRect((i + 0.5) * w / doors - dw / 2, sy + shopH * 0.3, dw, shopH * 0.7);
        }

        // Parapet along the roof.
        g.fillStyle = "#14141f";
        g.fillRect(-4, -8, w + 8, 12);
        g.strokeStyle = inkC;
        g.lineWidth = 2;
        g.strokeRect(-4, -8, w + 8, 12);

        // The roof kit: a water tower, an antenna, or vents.
        const kit = f(6);
        if (kit < 0.45) {
            const tw = w * 0.2, th = tw * 1.1, tx = w * (0.15 + 0.5 * f(7)), base = -8;
            const legH = th * 0.55;
            g.strokeStyle = inkC;
            g.lineWidth = 2;
            g.beginPath();
            for (const lx of [tx + tw * 0.15, tx + tw * 0.85]) {
                g.moveTo(lx, base);
                g.lineTo(lx, base - legH);
            }
            g.moveTo(tx + tw * 0.15, base);
            g.lineTo(tx + tw * 0.85, base - legH);
            g.moveTo(tx + tw * 0.85, base);
            g.lineTo(tx + tw * 0.15, base - legH);
            g.stroke();
            g.fillStyle = "#6b3f2a";
            g.fillRect(tx, base - legH - th, tw, th);
            g.strokeRect(tx, base - legH - th, tw, th);
            g.strokeStyle = "rgba(0,0,0,0.45)";
            g.beginPath();
            for (let i = 1; i < 4; i++) {
                g.moveTo(tx, base - legH - th * i / 4);
                g.lineTo(tx + tw, base - legH - th * i / 4);
            }
            g.stroke();
            g.fillStyle = "#3a2350";
            g.strokeStyle = inkC;
            g.beginPath();
            g.moveTo(tx - 4, base - legH - th);
            g.lineTo(tx + tw / 2, base - legH - th - tw * 0.45);
            g.lineTo(tx + tw + 4, base - legH - th);
            g.closePath();
            g.fill();
            g.stroke();
        } else if (kit < 0.75) {
            const ax = w * (0.3 + 0.4 * f(7)), ah = Math.min(root.above - 20, h * 0.3);
            g.strokeStyle = inkC;
            g.lineWidth = 3;
            g.beginPath();
            g.moveTo(ax, -8);
            g.lineTo(ax, -8 - ah);
            g.stroke();
            g.lineWidth = 2;
            g.beginPath();
            for (let i = 1; i <= 3; i++) {
                const y = -8 - ah * i / 4, s = 10 - i * 2;
                g.moveTo(ax - s, y);
                g.lineTo(ax + s, y);
            }
            g.stroke();
            g.fillStyle = "#ff3b30";
            g.beginPath();
            g.arc(ax, -8 - ah, 4, 0, Math.PI * 2);
            g.fill();
        } else {
            g.fillStyle = "#2b2d40";
            g.strokeStyle = inkC;
            g.lineWidth = 2;
            for (let i = 0; i < 2; i++) {
                const vx = w * (0.15 + 0.45 * i + 0.1 * f(8 + i)), vw = w * 0.16, vh = vw * 0.6;
                g.fillRect(vx, -8 - vh, vw, vh);
                g.strokeRect(vx, -8 - vh, vw, vh);
            }
        }

        // The ink outline last, over everything on the facade.
        g.strokeStyle = inkC;
        g.lineWidth = ink;
        g.strokeRect(ink / 2, ink / 2, w - ink, h - ink);
    }

    // The spare: a steel frame going up, a crane over it.
    function paintFrame(g) {
        const w = width, h = height, inkC = String(Theme.ink), steel = "#c8643a";
        const cols = 4, floors = 5, bay = w / (cols - 1), fl = h / floors;
        const beam = (x0, y0, x1, y1, thin) => {
            g.beginPath();
            g.moveTo(x0, y0);
            g.lineTo(x1, y1);
            g.strokeStyle = inkC;
            g.lineWidth = thin ? 4 : 7;
            g.stroke();
            g.strokeStyle = steel;
            g.lineWidth = thin ? 2 : 3;
            g.stroke();
        };
        for (let i = 0; i < floors; i++)
            for (let c = 0; c < cols - 1; c++)
                if ((i + c) % 2 === 0) {
                    beam(c * bay, h - i * fl, (c + 1) * bay, h - (i + 1) * fl, true);
                    beam((c + 1) * bay, h - i * fl, c * bay, h - (i + 1) * fl, true);
                }
        for (let c = 0; c < cols; c++)
            beam(c * bay, h, c * bay, c === cols - 1 ? -fl * 0.6 : 0, false);
        for (let i = 0; i <= floors; i++)
            beam(0, h - i * fl, w, h - i * fl, false);

        // The crane: a lattice mast on the right, a jib out over the frame,
        // a hook on a line.
        const mx = w * 0.92, top = -root.above + 16;
        beam(mx, h, mx, top, false);
        beam(mx + 12, h, mx + 12, top + 10, false);
        for (let y = h; y > top + 30; y -= 26)
            beam(mx, y, mx + 12, y - 26, true);
        beam(-w * 0.15, top + 6, mx + w * 0.25, top + 6, false);
        beam(mx + 6, top - 18, -w * 0.1, top + 6, true);
        beam(mx + 6, top - 18, mx + w * 0.22, top + 6, true);
        g.strokeStyle = inkC;
        g.lineWidth = 2;
        g.beginPath();
        g.moveTo(w * 0.2, top + 6);
        g.lineTo(w * 0.2, top + root.above * 0.45);
        g.stroke();
        g.fillStyle = "#ffd23f";
        g.fillRect(w * 0.2 - 5, top + root.above * 0.45, 10, 10);
        g.strokeRect(w * 0.2 - 5, top + root.above * 0.45, 10, 10);
    }

    // The screen's glow: brighter on the selected one.
    Repeater {
        model: root.half ? 0 : 3

        Rectangle {
            required property int index
            readonly property real grow: root.bezel + (index + 1) * (root.selected ? 7 : 4)
            x: root.screen.x - grow
            y: root.screen.y - grow
            width: root.screen.width + 2 * grow
            height: root.screen.height + 2 * grow
            color: root.selected ? Theme.highlight : "#ffdc78"
            opacity: (root.selected ? 0.24 : 0.1) / (index + 1)
        }
    }

    // The bezel the screen sits in, with lamps along the top.
    Rectangle {
        x: root.screen.x - root.bezel
        y: root.screen.y - root.bezel
        width: root.screen.width + 2 * root.bezel
        height: root.screen.height + 2 * root.bezel
        color: "#0b0b0f"
        border.color: root.selected ? Theme.highlight : Theme.ink
        border.width: root.selected ? 5 : 2
    }
    Repeater {
        model: root.half ? 0 : 4

        Rectangle {
            required property int index
            width: 10
            height: 6
            x: root.screen.x + (index + 0.5) * root.screen.width / 4 - width / 2
            y: root.screen.y - root.bezel - height
            color: "#2b2d40"
            border.color: Theme.ink
            border.width: 1

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.bottom
                width: 6
                height: 3
                color: Theme.highlight
                opacity: root.selected ? 1 : 0.6
            }
        }
    }

    Item {
        id: slot
        x: root.screen.x
        y: root.screen.y
        width: root.screen.width
        height: root.screen.height
    }

    // The ticker: what's running on the selected one.
    Rectangle {
        visible: root.selected && root.ticker !== ""
        x: root.screen.x - root.bezel
        y: root.screen.y + root.screen.height + root.bezel + 4
        width: root.screen.width + 2 * root.bezel
        height: tickerText.implicitHeight + 6
        color: Theme.ink
        border.color: Theme.highlight
        border.width: 1
        clip: true

        Text {
            id: tickerText
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.ticker
            color: Theme.highlight
            font.family: Mode.style("titleFont")
            font.pixelSize: Math.round(Math.max(13, root.screen.height * 0.09))
            font.letterSpacing: 1
        }
    }

    // The number, on a sign over the shop front.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - root.shopH * 1.35 - height - 4
        width: number.implicitWidth + 18
        height: number.implicitHeight + 2
        color: root.half ? "#2b2d40" : Theme.ink
        border.color: root.selected ? Theme.highlight : "#f2f2f2"
        border.width: 2

        Text {
            id: number
            anchors.centerIn: parent
            text: root.workspace
            color: root.half ? Theme.text : Theme.highlight
            font.family: Mode.style("titleFont")
            font.pixelSize: Math.round(Math.max(20, root.screen.height * (root.selected ? 0.2 : 0.17)))
        }
    }
}

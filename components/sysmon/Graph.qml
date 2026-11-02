import QtQuick
import qs.core

// A line graph of up to 60 values (0..1), newest at the right edge, with a
// faint fill under the line. Redrawn whenever the values change.
Canvas {
    id: root

    property var values: []
    readonly property int slots: 60

    onValuesChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const v = values ?? [];
        if (v.length < 2)
            return;
        const step = width / (slots - 1);
        const x = i => width - (v.length - 1 - i) * step;
        const y = val => height - Math.max(0, Math.min(1, val)) * (height - 2) - 1;
        ctx.beginPath();
        ctx.moveTo(x(0), y(v[0]));
        for (let i = 1; i < v.length; i++)
            ctx.lineTo(x(i), y(v[i]));
        ctx.strokeStyle = Theme.accent;
        ctx.lineWidth = 2;
        ctx.lineJoin = "round";
        ctx.stroke();
        ctx.lineTo(x(v.length - 1), height);
        ctx.lineTo(x(0), height);
        ctx.closePath();
        ctx.fillStyle = Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.15);
        ctx.fill();
    }
}

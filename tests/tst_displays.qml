import QtQuick
import QtTest
import "../services/lib/displays.js" as D
import "../core/lib/overrides.js" as O

TestCase {
    name: "Displays"

    function test_normalMode() {
        compare(D.normalMode("1920x1080@144.00Hz"), "1920x1080@144.00");
        compare(D.normalMode("1920x1080@60.02Hz"), "1920x1080@60.02");
        compare(D.normalMode("2560x1440@59.951Hz"), "2560x1440@59.95");
        compare(D.normalMode("1280x720@60"), "1280x720@60.00");
        compare(D.normalMode("preferred"), null);
        compare(D.normalMode(""), null);
    }
    // The live state and the mode list must compare equal for the choice to show.
    function test_normalModeMatchesMonitorState() {
        const m = { width: 1920, height: 1080, refreshRate: 144.00301, x: 0, y: 0, scale: 1, disabled: false };
        compare(D.normalMode("1920x1080@144.00Hz"), O.monitorState(m).mode);
    }
    function test_modeLabel() {
        compare(D.modeLabel("1920x1080@144.00"), "1920 × 1080, 144 Hz");
        compare(D.modeLabel("1920x1080@60.02"), "1920 × 1080, 60.02 Hz");
        compare(D.modeLabel("odd"), "odd");
    }
    function test_scaleLabel() {
        compare(D.scaleLabel(1), "100 %");
        compare(D.scaleLabel(1.25), "125 %");
        compare(D.scaleLabel(1.7777777), "178 %");
    }
    function test_logicalSize() {
        compare(D.logicalSize(1920, 1080, 1, 0), { w: 1920, h: 1080 });
        compare(D.logicalSize(1920, 1080, 1.25, 0), { w: 1536, h: 864 });
        compare(D.logicalSize(2560, 1440, 2, 0), { w: 1280, h: 720 });
        compare(D.logicalSize(1920, 1080, 1, 1), { w: 1080, h: 1920 });
        compare(D.logicalSize(1920, 1080, 0, 0), { w: 1920, h: 1080 });
    }
    function test_parsePosition() {
        compare(D.parsePosition("0x0"), { x: 0, y: 0 });
        compare(D.parsePosition("-1920x-40"), { x: -1920, y: -40 });
        compare(D.parsePosition("auto"), null);
    }
    function test_boundsAndRightOf() {
        const rs = [{ x: 0, y: 0, w: 1920, h: 1080 }, { x: 1920, y: -200, w: 1280, h: 720 }];
        compare(D.bounds(rs), { x: 0, y: -200, w: 3200, h: 1280 });
        compare(D.rightOf(rs), { x: 3200, y: -200 });
        compare(D.rightOf([]), { x: 0, y: 0 });
    }
    function test_snapAlone() {
        compare(D.snap({ x: 12.4, y: -3.6, w: 100, h: 50 }, [], 10), { x: 12, y: -4 });
    }
    function test_snapRight() {
        const a = { x: 0, y: 0, w: 1920, h: 1080 };
        // Dropped a little past a's right edge, a bit low: sticks to the edge.
        compare(D.snap({ x: 1990, y: 300, w: 1280, h: 720 }, [a], 0), { x: 1920, y: 300 });
        // Within the threshold of a's top: lines up with it.
        compare(D.snap({ x: 1900, y: 30, w: 1280, h: 720 }, [a], 50), { x: 1920, y: 0 });
        // Or its bottom.
        compare(D.snap({ x: 1900, y: 340, w: 1280, h: 720 }, [a], 50), { x: 1920, y: 360 });
    }
    function test_snapLeftAboveBelow() {
        const a = { x: 0, y: 0, w: 1920, h: 1080 };
        compare(D.snap({ x: -1300, y: 100, w: 1280, h: 720 }, [a], 0), { x: -1280, y: 100 });
        compare(D.snap({ x: 200, y: -700, w: 1280, h: 720 }, [a], 0), { x: 200, y: -720 });
        compare(D.snap({ x: 200, y: 1200, w: 1280, h: 720 }, [a], 0), { x: 200, y: 1080 });
    }
    // Pulled back so it still shares part of the edge, never just a corner.
    function test_snapKeepsContact() {
        const a = { x: 0, y: 0, w: 1920, h: 1080 };
        compare(D.snap({ x: 2000, y: 5000, w: 1280, h: 720 }, [a], 0), { x: 1919, y: 1080 });
    }
    // Dropped on top of a monitor: moved off it.
    function test_snapOverlapping() {
        const a = { x: 0, y: 0, w: 1920, h: 1080 };
        compare(D.snap({ x: 1800, y: 100, w: 1280, h: 720 }, [a], 0), { x: 1920, y: 100 });
    }
    // The nearest edge of either; a spot overlapping the other is skipped.
    function test_snapTwoOthers() {
        const a = { x: 0, y: 0, w: 1920, h: 1080 };
        const b = { x: 1920, y: 0, w: 1920, h: 1080 };
        compare(D.snap({ x: 3900, y: 0, w: 1280, h: 1024 }, [a, b], 0), { x: 3840, y: 0 });
        // Right of a would land on b; below a is nearest instead.
        compare(D.snap({ x: 1000, y: 1000, w: 1280, h: 1024 }, [a, b], 0), { x: 1000, y: 1080 });
    }
    // Logical sizes: a scale 2 4K monitor is as wide as a 1080p one at 1.
    function test_snapUsesLogical() {
        const a = { x: 0, y: 0 };
        Object.assign(a, D.logicalSize(3840, 2160, 2, 0));
        const s = D.logicalSize(1920, 1080, 1.25, 0);
        compare(D.snap({ x: 1950, y: 0, w: s.w, h: s.h }, [a], 0), { x: 1920, y: 0 });
    }
    function test_keptValue() {
        const v = { mode: "1920x1080@60.02", position: "0x0", scale: 1.75, enabled: true };
        // Landed, with the scale rounded and the monitor moved: the live state.
        const live = { mode: "1920x1080@60.02", position: "10x0", scale: 1.7777, enabled: true };
        compare(D.keptValue(live, v), live);
        // Undone meanwhile (turned off again, other mode, back to the old
        // scale) or not read: the value asked for.
        compare(D.keptValue(Object.assign({}, live, { enabled: false }), v), v);
        compare(D.keptValue(Object.assign({}, live, { mode: "1920x1080@144.00" }), v), v);
        compare(D.keptValue(Object.assign({}, live, { scale: 1 }), v), v);
        compare(D.keptValue(null, v), v);
        // Off as asked: the live state (what an off monitor reports).
        const off = { mode: "0x0@0.00", position: "0x0", scale: 1, enabled: false };
        compare(D.keptValue(off, Object.assign({}, v, { enabled: false })), off);
    }
}

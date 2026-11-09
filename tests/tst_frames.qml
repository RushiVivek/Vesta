import QtQuick
import QtTest
import "../core/lib/modes.js" as M

// The drawing seam: modes say how surfaces are drawn (frames, style), and
// Normal's single Plain frame draws exactly what the component asks for.
TestCase {
    name: "Frames"

    // qs.core is the test stand-in (tests/stubs, given with -import).
    function build(path) {
        const c = Qt.createComponent(Qt.resolvedUrl(path));
        if (c.status !== Component.Ready)
            fail(c.errorString());
        return c.createObject(this);
    }

    function normalPack() {
        return build("../modes/normal/ModePack.qml");
    }


    function plain(props) {
        const p = build("../modes/normal/Plain.qml");
        for (const k in props)
            p[k] = props[k];
        return p;
    }

    // A ModeFrame with every hint given, so nothing reads Mode or Theme.
    function modeFrame(frame) {
        const m = Qt.createQmlObject('import QtQuick; import qs.core\n'
            + 'ModeFrame { width: 50; height: 20; radius: 3; color: "#000000"; borderColor: "#000000"; borderWidth: 1; textColor: "#010203"; mutedColor: "#040506"\n'
            + '  Item { objectName: "kid" } }', this, "frame");
        m.frame = frame;
        return m;
    }

    function plainUrlComponent() {
        return Qt.createComponent(Qt.resolvedUrl("../modes/normal/Plain.qml"));
    }

    function test_normalDefinesEveryRole() {
        const f = normalPack().frames;
        for (const role of M.FRAME_ROLES)
            verify(f[role] !== undefined, role);
        compare(f.title, null);
        // The phone's boxes Normal never drew: nothing, no padding.
        compare(f.caption, null);
        compare(f.tag, null);
        compare(f.strip, null);
    }

    // Normal never leads workspace switches: Hyprland and the user's binds
    // stay as they are.
    function test_normalHasNoWorkspaceSwitch() {
        compare(normalPack().workspaceSwitch, null);
    }

    function test_rolesListed() {
        compare(M.FRAME_ROLES, ["bar", "panel", "bubble", "osd", "pill", "title", "card", "button", "scrim", "device", "control", "track", "knob", "caption", "tile", "badge", "tag", "strip", "key"]);
    }

    function test_framesFallBackPerRole() {
        const defs = { normal: { frames: { panel: "N", bar: "B" } }, x: { frames: { bar: "X" } } };
        compare(M.resolve(defs, "x", "frames", "panel"), "N");
        compare(M.resolve(defs, "x", "frames", "bar"), "X");
    }

    function test_normalStyle() {
        const s = normalPack().style;
        compare(s.corners, 1);
        compare(s.titleFont, "Inter");
        compare(s.titleScale, 1);
        compare(s.bodyFont, "Inter");
        compare(s.bodyScale, 1);
        // The phone's Home key: a plain circle.
        compare(s.homeGlyph, 0xF0766);
        // The phone's date: long, under the time, no AM/PM.
        compare(s.phone.dateFormat, "dddd, d MMMM");
        compare(s.phone.dateInline, false);
        compare(s.phone.meridiem, false);
    }

    // A frame learns its place in a row (index) and may tilt and pad what
    // it holds; with no frame, nothing tilts or pads.
    function test_indexTiltPaddingPass() {
        const c = Qt.createQmlObject('import QtQuick; import qs.core\n'
            + 'Component { Frame { objectName: "f"; tilt: -2; padding: 5; letterSpacing: 3 } }', this, "c");
        const m = modeFrame(c);
        m.index = 4;
        compare(m.tilt, -2);
        compare(m.padding, 5);
        compare(m.letterSpacing, 3);
        compare(findChild(m, "f").index, 4);
        m.frame = null;
        wait(0);
        compare(m.tilt, 0);
        compare(m.padding, 0);
        compare(m.letterSpacing, 0);
    }

    function test_plainDrawsHints() {
        const p = plain({ radius: 7, color: "#123456", borderColor: "#abcdef", borderWidth: 2, textColor: "#ffffff" });
        const r = findChild(p, "fill");
        compare(r.radius, 7);
        compare(r.color, Qt.color("#123456"));
        compare(r.border.width, 2);
        compare(r.border.color, Qt.color("#abcdef"));
        compare(p.foreground, Qt.color("#ffffff"));
        compare(p.extraHeight, 0);
        compare(p.inset, 0);
    }

    function test_nullFrameStillShowsContent() {
        const m = modeFrame(null);
        // Not hidden by the frame (the test window itself isn't shown).
        const kid = findChild(m, "kid");
        verify(kid !== null);
        compare(kid.parent.visible, m.visible);
        compare(m.foreground, Qt.color("#010203"));
        compare(m.muted, Qt.color("#040506"));
        compare(m.extraHeight, 0);
        compare(m.inset, 0);
        // Headings in the content's own colour; no drop under titles.
        compare(m.heading, Qt.color("#010203"));
        compare(m.letterShadow, Qt.color("transparent"));
        // Text on it as the component writes it.
        compare(m.capitalization, Font.MixedCase);
        compare(m.strong, false);
        // Accents and alerts drawn on it: the theme's.
        compare(m.emphasis, Qt.color("#c8102e"));
        compare(m.alert, Qt.color("#ff5a3c"));
    }

    function test_frameSwapKeepsChildren() {
        const c = plainUrlComponent();
        const m = modeFrame(c);
        verify(findChild(m, "fill") !== null);
        const kid = findChild(m, "kid");
        m.frame = null;
        wait(0); // the old frame is deleted later
        compare(findChild(m, "fill"), null);
        m.frame = c;
        compare(findChild(m, "kid"), kid);
        verify(findChild(m, "fill") !== null);
        // The hints reach the loaded frame.
        compare(findChild(m, "fill").radius, 3);
    }

    // Normal's heading is exactly the Text it replaces: same size, colour
    // and letters, no padding.
    function test_titleOnNormalIsPlainText() {
        const t = Qt.createQmlObject('import QtQuick; import qs.core\n'
            + 'ModeTitle { frame: null; text: "Keys"; pixelSize: 16; textColor: "#112233"; capitalization: Font.AllUppercase; bottomPadding: 4 }', this, "title");
        const ref = Qt.createQmlObject('import QtQuick\n'
            + 'Text { text: "Keys"; font.family: "Inter"; font.weight: Font.DemiBold; font.pixelSize: 16; font.capitalization: Font.AllUppercase; bottomPadding: 4 }', this, "ref");
        compare(t.implicitWidth, ref.implicitWidth);
        compare(t.implicitHeight, ref.implicitHeight);
        const label = findChild(t, "label");
        compare(label.color, Qt.color("#112233"));
        compare(label.font.capitalization, Font.AllUppercase);
    }

    // A binding on a property named on<Capital>... (onAccent) reads back
    // black in this Qt, so Theme must set onAccent by hand, never bind it
    // (white heading letters on Spider-Man's red came out black).
    function test_themeDoesNotBindOnAccent() {
        const xhr = new XMLHttpRequest();
        xhr.open("GET", Qt.resolvedUrl("../core/Theme.qml"), false);
        xhr.send();
        verify(!/property color onAccent\s*:/.test(xhr.responseText), "onAccent is bound");
        verify(/onAccent = blend\("onAccent"\)/.test(xhr.responseText), "onAccent never set");
    }
}

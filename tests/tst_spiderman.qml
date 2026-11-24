import QtQuick
import QtTest
import "../core/lib/modes.js" as M
import "../modes/spiderman/visit"
import "../components/visitor"

TestCase {
    name: "SpiderMan"

    // Roles the spec sets by hand for the calmer app palette.
    readonly property var overridden: [
        "background", "surface", "surface_dim", "surface_container_lowest",
        "surface_container_low", "surface_container", "surface_container_high",
        "surface_container_highest", "surface_variant", "surface_bright",
        "on_surface", "on_background", "on_surface_variant",
        "primary", "on_primary", "primary_container", "on_primary_container",
        "secondary", "on_secondary", "secondary_container", "on_secondary_container",
        "tertiary", "on_tertiary", "tertiary_container", "on_tertiary_container",
        "error", "on_error", "error_container", "on_error_container",
        "outline", "outline_variant", "shadow", "scrim"
    ]

    function colors() {
        const xhr = new XMLHttpRequest();
        xhr.open("GET", Qt.resolvedUrl("../modes/spiderman/matugen.json"), false);
        xhr.send();
        return JSON.parse(xhr.responseText).colors;
    }

    // matugen refuses a file missing any of the three variants, and the
    // user's templates read both .default and .dark.
    function test_matugenAllRoles() {
        const c = colors();
        for (const role of overridden)
            verify(c[role] !== undefined, role + " missing");
        for (const role in c) {
            const v = c[role];
            verify(v.dark && v.default && v.light, role + " lacks a variant");
            compare(v.default.color, v.dark.color, role);
            compare(v.light.color, v.dark.color, role);
        }
    }

    function test_matugenOverrides() {
        const c = colors();
        compare(c.surface.dark.color, "#0f1a33");
        compare(c.primary.dark.color, "#e23636");
        compare(c.secondary.dark.color, "#ffd23f");
    }

    // Build the pack from its source, with qs.core the test stand-in
    // (tests/stubs), so Settings is the stub singleton.
    function pack() {
        const url = Qt.resolvedUrl("../modes/spiderman/ModePack.qml");
        const xhr = new XMLHttpRequest();
        xhr.open("GET", url, false);
        xhr.send();
        return Qt.createQmlObject(xhr.responseText, this, url);
    }

    // The lock follows the Cosmic skin picked in Settings → Look (Settings is the qs.core stub).
    function test_lockFollowsTheCosmicSkin() {
        const st = Qt.createQmlObject("import QtQuick; import qs.core; QtObject { property var s: Settings }", this).s;
        const before = [st.switchFigure, st.switchSkin];
        const p = pack();
        compare(p.lockTheme, "spider-man");
        st.switchFigure = "cosmic"; st.switchSkin = "black-suit";
        compare(p.lockSettings, { "spider-man.suit": "black-suit" });
        st.switchFigure = ""; st.switchSkin = "";
        compare(p.lockSettings, { "spider-man.suit": "default" });
        st.switchFigure = "luka"; st.switchSkin = "default";
        compare(p.lockSettings, {});
        st.switchFigure = before[0]; st.switchSkin = before[1];
        p.destroy();
    }

    function test_packLoads() {
        const p = pack();
        compare(p.name, "spiderman");
        compare(p.displayName, "Spider-Man");
        compare(p.colors.ink, "#0b0b0f");
        compare(p.colors.highlight, "#ffd23f");
        compare(p.wallpapers.folder, "~/Pictures/vesta-modes/spider-man");
        compare(p.wallpapers.first, "wallhaven-21z7w6.jpg");
        compare(p.cursor.theme, "vesta-spider");
        verify(p.matugen.startsWith("/") && p.matugen.endsWith("/modes/spiderman/matugen.json"), p.matugen);
        p.destroy();
    }

    // ── round 2: the comic look ──

    // One frame from source, with qs.core the test stand-in (tests/stubs).
    function frame(name, props) {
        const c = Qt.createComponent(Qt.resolvedUrl("../modes/spiderman/" + name + ".qml"));
        if (c.status !== Component.Ready)
            fail(c.errorString());
        return c.createObject(this, Object.assign({ width: 120, height: 40 }, props ?? {}));
    }

    function fileSize(path) {
        const xhr = new XMLHttpRequest();
        xhr.open("GET", Qt.resolvedUrl(path), false);
        xhr.send();
        return xhr.response ? xhr.responseText.length : 0;
    }

    // Nothing may fall back to Normal's look.
    function test_everyRoleIsComic() {
        const f = pack().frames;
        for (const role of M.FRAME_ROLES)
            verify(f[role] !== undefined && f[role] !== null, role);
    }

    function test_style() {
        const s = pack().style;
        compare(s.corners, 0);
        compare(s.titleFont, "Bangers");
        // Bangers is narrow capitals: bigger to read the same.
        compare(s.titleScale, 1.45);
        // Vesta's own text in comic lettering that still reads small.
        compare(s.bodyFont, "Comic Neue");
        // Comic Neue runs small and thin: a size up.
        compare(s.bodyScale, 1.15);
        // The phone's Home key: a spider.
        compare(s.homeGlyph, 0xF11EA);
        // The phone's date short, beside the weather; a small AM/PM.
        compare(s.phone.dateFormat, "ddd, d MMM");
        compare(s.phone.dateInline, true);
        compare(s.phone.meridiem, true);
    }

    // The phone as mockup A: a tilted yellow caption with red lettering,
    // red/blue/yellow tiles in turn, starburst numbers, white name tags,
    // black strips and white keys edged in yellow.
    function test_phoneLikeMockup() {
        const cap = frame("Caption");
        compare(findChild(cap, "inkBody").color, Qt.color("#ffd23f"));
        // Under it, a second yellow plate (not a black shadow).
        const plate = findChild(cap, "plate");
        verify(plate !== null);
        verify(plate.color.r > 0.8 && plate.color.g > 0.6 && plate.color.b < 0.4, plate.color);
        compare(findChild(cap, "shadowFull").visible, false);
        // The numbers a little apart.
        compare(cap.letterSpacing, 3);
        compare(cap.foreground, Qt.color("#c8102e"));
        compare(cap.letterShadow, Qt.color("#0b0b0f"));
        compare(cap.tilt, -2);
        compare(cap.padding, 8);
        compare(cap.inset, 6);

        const fills = ["#c8102e", "#1c3f94", "#ffd23f", "#c8102e"];
        for (let i = 0; i < 4; i++)
            compare(findChild(frame("ComicTile", { index: i }), "inkBody").color, Qt.color(fills[i]), "tile " + i);
        compare(frame("ComicTile", { index: 0 }).foreground, Qt.color("#ffffff"));
        compare(frame("ComicTile", { index: 2 }).foreground, Qt.color("#0b0b0f"));

        const star = frame("Starburst", { width: 20, height: 20 });
        compare(findChild(star, "star").fillColor, Qt.color("#ffd23f"));
        compare(star.foreground, Qt.color("#0b0b0f"));
        // Bigger than Normal's dot: the number reads inside the points.
        compare(star.padding, 5);

        const tag = frame("Tag");
        compare(findChild(tag, "inkBody").color, Qt.color("#f2f2f2"));
        compare(tag.foreground, Qt.color("#0b0b0f"));
        compare(tag.capitalization, Font.AllUppercase);
        compare(tag.strong, true);
        compare(tag.padding, 4);

        const strip = frame("InkStrip");
        compare(findChild(strip, "strip").color, Qt.color("#0b0b0f"));
        compare(strip.foreground, Qt.color("#ffffff"));
        compare(strip.strong, true);
        // Plain ink, no yellow rule along its edges (the user's call).
        compare(findChild(strip, "edge"), null);

        const key = frame("ComicKey");
        compare(findChild(key, "inkBody").color, Qt.color("#f2f2f2"));
        compare(key.foreground, Qt.color("#0b0b0f"));
    }

    function test_everyFrameBuilds() {
        for (const name of ["ComicControl", "ComicTrack", "ComicKnob", "ComicDevice", "ComicBar", "ComicPanel", "Bubble", "Pill", "TitleStrip", "ComicCard", "ComicButton", "Scrim", "Caption", "ComicTile", "Starburst", "Tag", "InkStrip", "ComicKey"])
            verify(frame(name) !== null, name);
    }

    function test_bubbleIsReadable() {
        const b = frame("Bubble");
        compare(b.foreground, Qt.color("#0b0b0f"));
        verify(b.extraHeight > 0);
        // The mockup's bubble: its heading in red comic lettering.
        compare(b.heading, Qt.color("#c8102e"));
    }

    function test_activePillIsYellowWithInk() {
        const p = frame("Pill", { active: true });
        compare(p.fillColor, Qt.color("#ffd23f"));
        compare(p.foreground, Qt.color("#0b0b0f"));
        compare(frame("Pill", { filled: true }).fillColor, Qt.color("#1c3f94"));
    }

    function test_barEdgeFacesWindows() {
        compare(frame("ComicBar", { barAtBottom: true }).edgeAtTop, true);
        compare(frame("ComicBar", { barAtBottom: false }).edgeAtTop, false);
    }

    // The hard shadow takes room at the right and bottom: content keeps
    // clear of it by this much.
    function test_shadowInsets() {
        compare(frame("ComicPanel").inset, 6);
        compare(frame("ComicCard").inset, 3);
        compare(frame("ComicButton").inset, 4);
        compare(frame("TitleStrip").inset, 3);
    }

    // A card with no fill of its own (the overview's, drawn over the
    // workspace's windows) must not hide what's under it: the hard shadow
    // only shows outside the box.
    function test_transparentCardShowsThrough() {
        const card = frame("ComicCard", { width: 60, height: 40, color: "transparent" });
        const box = findChild(card, "inkBody");
        // Not drawn as an opaque box (whose full shadow sits behind it)...
        compare(box.parent.opaque, false);
        // ...but as strips entirely right of or below the box.
        for (const name of ["shadowRight", "shadowBottom"]) {
            const k = findChild(card, name);
            verify(k.width > 0 && k.height > 0, name);
            verify(k.x >= box.width || k.y >= box.height, name + " covers the box");
        }
        compare(frame("ComicCard", { color: "#123456" }).children[0].opaque, true);
    }

    // The mockup's panel: comic blue under the dots; headings with an ink
    // drop under the letters.
    function test_panelAndTitleLikeMockup() {
        // Bluer than the navy base, but not the surface blue that rows and
        // buttons inside already use (they'd vanish into it).
        const fill = findChild(frame("ComicPanel"), "inkBody").color;
        verify(fill.b > Qt.color("#0f1a33").b && fill.b < Qt.color("#1c3f94").b, fill);
        compare(frame("TitleStrip").letterShadow, Qt.color("#0b0b0f"));
    }

    // The first mockup's rows: white inked boxes with ink bold capitals,
    // yellow when on; a row Normal leaves see-through stays empty until
    // hovered or picked, so lists don't turn into walls of boxes.
    function test_controlsLikeMockup() {
        const c = frame("ComicControl", { color: "#1c3f94" });
        compare(findChild(c, "inkBody").color, Qt.color("#f2f2f2"));
        compare(c.foreground, Qt.color("#0b0b0f"));
        compare(c.capitalization, Font.AllUppercase);
        compare(c.strong, true);
        compare(findChild(frame("ComicControl", { color: "#1c3f94", active: true }), "inkBody").color, Qt.color("#ffd23f"));
        // A main action (filled) is yellow too.
        compare(findChild(frame("ComicControl", { color: "#1c3f94", filled: true }), "inkBody").color, Qt.color("#ffd23f"));
        // A destructive action (urgent) is red with white letters.
        const del = frame("ComicControl", { color: "#ff5a3c", urgent: true });
        compare(findChild(del, "inkBody").color, Qt.color("#c8102e"));
        compare(del.foreground, Qt.color("#ffffff"));
        // Not drawn: its text stays the panel's own, as written.
        const bare = frame("ComicControl", { color: "transparent", textColor: "#f2f2f2" });
        compare(bare.drawn, false);
        compare(bare.foreground, Qt.color("#f2f2f2"));
        compare(bare.capitalization, Font.MixedCase);
        compare(frame("ComicControl", { color: "transparent", active: true }).drawn, true);
        // A switch's track turns red when on; a slider's is white.
        compare(findChild(frame("ComicTrack", { active: true }), "inkBody").color, Qt.color("#c8102e"));
        compare(findChild(frame("ComicTrack", {}), "inkBody").color, Qt.color("#f2f2f2"));
        // What fills a white track (the song's progress): red.
        compare(frame("ComicTrack", {}).foreground, Qt.color("#c8102e"));
    }

    // Red on the red bar would vanish: accents turn yellow, alerts ink.
    function test_barAccentsRead() {
        const b = frame("ComicBar");
        compare(b.emphasis, Qt.color("#ffd23f"));
        compare(b.alert, Qt.color("#0b0b0f"));
        compare(b.foreground, Qt.color("#ffffff"));
        // Quieter text (the song playing) is still full white: 80 % washed
        // out on the red.
        compare(b.muted, Qt.color("#ffffff"));
        // ...and bolder, so it holds up on the red.
        compare(b.strong, true);
    }

    function test_fontAndArtShipped() {
        for (const f of ["fonts/Bangers-Regular.ttf", "fonts/OFL.txt", "fonts/ComicNeue-Regular.ttf", "fonts/ComicNeue-Bold.ttf", "fonts/OFL-ComicNeue.txt", "art/halftone.png", "art/halftone.svg"])
            verify(fileSize("../modes/spiderman/" + f) > 0, f);
    }

    // The phone's case has an even outline: no offset shadow peeking out at
    // its rounded corners.
    function test_phoneCaseEven() {
        const f = frame("ComicDevice", { width: 300, height: 600, radius: 44 });
        compare(f.inset, 0);
        const box = f.children[0];
        compare(box.shadow, 0);
        compare(box.strokeWidth, 4);
        f.destroy();
    }

    // ── the swing: a side-scroller figure made of moves ──

    function test_workspaceSwitch() {
        const p = pack();
        compare(p.workspaceSwitch.curve, [0.5, 0, 0.3, 1.12]);
        compare(p.workspaceSwitch.ms, 500);
        compare(p.workspaceSwitch.figures, undefined);
        verify(p.workspaceSwitch.overlay instanceof Component);
        p.destroy();
    }

    // The figures are the mode's, for every surface, not just the swing.
    function test_figuresForEverySurface() {
        const p = pack();
        compare(p.figures, "sprites");
        p.destroy();
    }

    // Every kind that hangs off a web has its choreography; the wallpaper
    // picker keeps Normal's for now.
    function test_choreographiesForEveryKind() {
        const p = pack();
        for (const k of ["panel", "spotlight", "osd", "switcher", "window", "sysmon", "popup"])
            verify(p.choreographies[k] instanceof Component, k);
        compare(p.choreographies.picker, undefined);
        // The power menu is the broken screen, which animates itself.
        verify(p.powerView instanceof Component);
        // The focus view is the skyline.
        verify(p.overviewView instanceof Component);
        verify(p.choreographies.power instanceof Component);
        compare(p.style.hangGap, 24);
        compare(p.style.fillScreen, true);
        compare(p.lingerMs, 1200);
        p.destroy();
    }

    // He shows up on panels by chance; every time until the user picks.
    function test_figureChanceDefault() {
        const xhr = new XMLHttpRequest();
        xhr.open("GET", Qt.resolvedUrl("../core/Settings.qml"), false);
        xhr.send();
        verify(xhr.responseText.indexOf("property real figureChance: 1") !== -1);
    }

    // No figure data: the moves still run (the web alone), so a fresh
    // install from GitHub still switches.
    function swing(props) {
        const c = Qt.createComponent(Qt.resolvedUrl("../modes/spiderman/Swing.qml"));
        if (c.status !== Component.Ready)
            fail(c.errorString());
        return c.createObject(this, Object.assign({ width: 1920, height: 1080, curve: [0.5, 0, 0.3, 1.12], ms: 500, speed: 1 }, props ?? {}));
    }

    function spyOn(s) {
        const spy = Qt.createQmlObject("import QtTest; SignalSpy { signalName: 'fired' }", this);
        spy.target = s;
        return spy;
    }

    // The windup is the run-in and the shot, about 370 ms.
    function test_leadFiresOnce() {
        const s = swing();
        const spy = spyOn(s);
        s.lead(1);
        verify(s.busy);
        wait(250);
        compare(spy.count, 0);
        tryCompare(spy, "count", 1, 300);
        wait(400);
        compare(spy.count, 1);
        tryCompare(s, "busy", false, 2000);
        s.destroy();
    }

    function test_fastSpeedFiresSooner() {
        const s = swing({ speed: 2 });
        const spy = spyOn(s);
        s.lead(-1);
        tryCompare(spy, "count", 1, 230);
        s.destroy();
    }

    function test_followNeverFires() {
        const s = swing();
        const spy = spyOn(s);
        s.follow(1);
        verify(s.busy);
        tryCompare(s, "busy", false, 2000);
        compare(spy.count, 0);
        s.destroy();
    }

    // Without figures the web still shoots and swings.
    function test_noArtStillFires() {
        const s = swing();
        const spy = spyOn(s);
        s.lead(1);
        tryCompare(spy, "count", 1, 450);
        wait(80);
        verify(s.pose !== null && s.pose.lines.length > 0, JSON.stringify(s.pose));
        compare(s.pose.role, "");
        tryCompare(s, "busy", false, 2000);
        s.destroy();
    }

    // A quick press the other way mid-swing: he swings straight back.
    function test_chainKeepsBusy() {
        const s = swing();
        const spy = spyOn(s);
        s.lead(1);
        wait(550);
        const before = s.pose;
        s.follow(-1);
        wait(30);
        verify(s.pose !== null && s.pose.lines.length > 0);
        wait(650);
        verify(s.busy, "still swinging back");
        tryCompare(s, "busy", false, 2000);
        compare(spy.count, 1);
        s.destroy();
    }

    // He lands as the switch ends: run 300 + shot 70 + slide 500.
    function test_landsAfterSwitch() {
        const s = swing();
        s.lead(1);
        wait(800);
        verify(s.pose.by !== "feet" || s.pose.y < s.ground, "still in the air at 800 ms");
        wait(150);
        compare(s.pose.by, "feet");
        s.destroy();
    }

    // A fake figure: sizes only (no images needed to place him).
    readonly property var fakeMeta: ({
        rotate: false, web: "web", tip: null, tipEnd: [],
        roles: { run: ["r"], shoot: "s", swing: ["h"], flip: ["f0", "f1", "f2", "f3", "f4"], land: ["l0", "l1"], stand: "st" },
        frames: {
            r: { w: 50, h: 40, hx: 30, hy: 2 }, s: { w: 40, h: 60, hx: 10, hy: 0 }, h: { w: 67, h: 56, hx: 13, hy: 0 },
            f0: { w: 40, h: 81, hx: 8, hy: 0 }, f1: { w: 40, h: 70, hx: 8, hy: 0 }, f2: { w: 50, h: 60, hx: 20, hy: 3 },
            f3: { w: 44, h: 56, hx: 30, hy: 0 }, f4: { w: 40, h: 66, hx: 8, hy: 0 },
            l0: { w: 60, h: 50, hx: 40, hy: 0 }, l1: { w: 60, h: 48, hx: 40, hy: 0 }, st: { w: 50, h: 65, hx: 20, hy: 0 }
        }
    })

    // Where the drawn frame's bottom and centre are, for a pose.
    function frameBox(s, pose) {
        const m = s.metric(pose.role), k = s.pixel, face = s.dir < 0 ? -1 : 1;
        if (pose.by === "feet")
            return { bottom: pose.y, centre: pose.x };
        return { bottom: pose.y + (m.h - m.hy) * k, centre: pose.x + face * (m.w / 2 - m.hx) * k };
    }

    // No jump when he lands: the tumble ends with its frame on the ground,
    // and the landing starts where the tumble's frame was.
    function test_landingDoesNotSnap() {
        for (const d of [1, -1]) {
            const s = swing({ packMeta: fakeMeta, packDir: "/nonexistent" });
            s.lead(d);
            let last = null, first = null;
            for (let i = 0; i < 200 && !first; i++) {
                wait(5);
                const p = s.pose;
                if (!p)
                    continue;
                if (p.by === "feet" && last && last.by === "hand" && s.clock > 600)
                    first = p;
                else if (p.by === "hand" && s.clock > 600)
                    last = p;
            }
            verify(last && first, "saw the tumble and the landing");
            const a = frameBox(s, last), b = frameBox(s, first);
            verify(Math.abs(a.bottom - b.bottom) < 12, "dir " + d + ": bottom " + a.bottom + " -> " + b.bottom + " " + JSON.stringify(last) + " px " + s.pixel);
            verify(Math.abs(a.centre - b.centre) < 12, "dir " + d + ": centre " + a.centre + " -> " + b.centre);
            s.destroy();
        }
    }

    // Moving a window across with him: a second web pulls it, only then.
    function test_pullsMovedWindow() {
        const s = swing({ carryRect: () => ({ x: 200, y: 300, w: 600, h: 400, old: false }) });
        s.lead(1);
        wait(560);
        verify(s.pose && s.pose.lines.length === 2, "a second web while swinging: " + JSON.stringify(s.pose));
        s.destroy();
        const t = swing();
        t.lead(1);
        wait(560);
        compare(t.pose.lines.length, 1);
        t.destroy();
    }

    function test_artShipped() {
        for (const f of ["art/web.png", "sprites/packs.json", "sprites/build.py"])
            verify(fileSize("../modes/spiderman/" + f) > 0, f);
    }

    // ── the visit (modes/spiderman/visit): drop, hang, wave, reel up ──

    readonly property var visitNames: ["VisitDrop", "VisitHang", "VisitWave", "VisitReelUp"]
    readonly property var visitRoles: ({
        hang: ["h0", "h1", "h2", "h3", "h4", "h5", "h6", "h7", "h8", "h9", "h10", "h11"],
        wave: ["w0", "w1", "w2", "w3", "w4", "w5", "w6", "w7", "w8", "w9", "w10", "w11"]
    })

    function visitMoves() {
        return visitNames.map(n => {
            const c = Qt.createComponent(Qt.resolvedUrl("../modes/spiderman/visit/" + n + ".qml"));
            if (c.status !== Component.Ready)
                fail(c.errorString());
            return c.createObject(this);
        });
    }

    function visitCtx(t0, start) {
        return { w: 1920, h: 1080, topInset: 36, x: 500, scale: 2, roles: visitRoles, rotate: true,
                 metric: n => ({ w: 55, h: 91, hx: 26, hy: 31, tx: 26 }), t0: t0, start: start };
    }

    // Each move's [t0, end] and the pose it starts from, played straight through.
    function visitPlan(moves) {
        const out = [];
        let t0 = 0, start = null;
        for (const m of moves) {
            const c = visitCtx(t0, start);
            const end = m.end(c);
            out.push({ m: m, c: c, t0: t0, end: end });
            start = m.pose(c, end);
            t0 = end;
        }
        return out;
    }

    function test_visitStartsAndEndsHidden() {
        const plan = visitPlan(visitMoves());
        const first = plan[0].m.pose(plan[0].c, 0);
        const lastP = plan[3];
        const last = lastP.m.pose(lastP.c, lastP.end);
        for (const p of [first, last]) {
            compare(p.by, "top");
            verify(p.y + 91 * 2 <= 36, JSON.stringify(p));
        }
        compare(first.x, 500);
    }

    function test_visitHangsAtInset() {
        const plan = visitPlan(visitMoves());
        compare(plan[0].m.pose(plan[0].c, plan[0].end).y, 36);
        for (const i of [1, 2])
            for (let t = plan[i].t0; t <= plan[i].end; t += 100)
                compare(plan[i].m.pose(plan[i].c, t).y, 36, plan[i].m + " t " + t);
    }

    function test_visitWavesOnce() {
        const w = visitPlan(visitMoves())[2];
        verify(visitRoles.wave.includes(w.m.pose(w.c, w.t0 + 600).role));
        verify(visitRoles.hang.includes(w.m.pose(w.c, w.t0 + 1500).role));
    }

    // 6300 ms on the visit's clock, which runs at Motion speed.
    function test_visitScalesWithSpeed() {
        const plan = visitPlan(visitMoves());
        compare(plan.map(p => p.end - p.t0), [900, 2500, 2200, 700]);
        compare(plan[3].end, 6300);
        const v = createTemporaryObject(visitorC, this, { speed: 2 });
        const slow = createTemporaryObject(visitorC, this, { speed: 0.5 });
        v.start(500);
        slow.start(500);
        wait(3300);
        verify(!v.busy);
        verify(slow.busy);
        compare(v.pose, null);
    }

    Component {
        id: visitorC
        Visitor {
            width: 1920; height: 1080; topInset: 36
            moveComponents: [vDrop, vHang, vWave, vReel]
            Component { id: vDrop; VisitDrop {} }
            Component { id: vHang; VisitHang {} }
            Component { id: vWave; VisitWave {} }
            Component { id: vReel; VisitReelUp {} }
        }
    }

    function test_modePackHasVisitor() {
        const p = pack();
        compare(p.visitor.length, 4);
        for (const c of p.visitor)
            verify(c instanceof Component);
        p.destroy();
    }
}

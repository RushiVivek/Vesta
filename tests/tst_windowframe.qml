import QtQuick
import QtTest
import "../core/lib/windowframe.js" as WF

TestCase {
    name: "WindowFrame"

    readonly property var frames: [
        { id: "ink", name: "Ink panel", image: "/a/ink.png", sizes: 16 },
        { id: "brush", name: "Brush", image: "/a/brush.png", sizes: 14 }
    ]

    function test_defaultIsFirst() {
        compare(WF.chosen(frames, undefined).id, "ink");
        compare(WF.chosen(frames, "").id, "ink");
    }

    function test_pickedFrame() {
        compare(WF.chosen(frames, "brush").id, "brush");
    }

    function test_noneIsOff() {
        compare(WF.chosen(frames, "none"), null);
        compare(WF.lua(null), "");
    }

    function test_noFrames() {
        compare(WF.chosen([], "ink"), null);
        compare(WF.chosen(undefined, undefined), null);
    }

    // A saved pick the mode no longer has: its first frame, not off.
    function test_unknownIdFallsBack() {
        compare(WF.chosen(frames, "gone").id, "ink");
    }

    function test_luaSetsPlugin() {
        const lua = WF.lua(frames[1]);
        verify(lua.includes('image = "/a/brush.png"'), lua);
        verify(lua.includes("sizes = 14"), lua);
        verify(lua.includes("insets = 0"), lua);
    }

    // A frame drawn partly under the window says how far in it sits.
    function test_luaInsets() {
        const lua = WF.lua({ id: "b", name: "B", image: "/a/b.png", sizes: 48, insets: 34 });
        verify(lua.includes("sizes = 48"), lua);
        verify(lua.includes("insets = 34"), lua);
    }

    // The art is drawn for scale 1, smooth, no blur: the user's own
    // imgborders settings (e.g. a scale of 20) mustn't carry over.
    function test_luaPinsDrawing() {
        const lua = WF.lua(frames[0]);
        verify(lua.includes("scale = 1,"), lua);
        verify(lua.includes("smooth = true"), lua);
        verify(lua.includes("blur = false"), lua);
    }

    // Without the plugin, its settings would be an error: only when loaded.
    function test_luaGuardedByPlugin() {
        const lua = WF.lua(frames[0]);
        const guard = lua.indexOf("hl.get_loaded_plugins()");
        const name = lua.indexOf('"imgborders"');
        const config = lua.indexOf("hl.config(");
        verify(guard >= 0 && name > guard && config > name, lua);
    }

    // An error in the frame (an imgborders that renamed a setting) must not
    // stop the Lua after it, such as a mode's workspace lead.
    function test_luaIsolated() {
        const lua = WF.lua(frames[0]);
        verify(lua.startsWith("do local ok, err = pcall(function()"), lua);
        verify(lua.includes(" end)\nif not ok then print(") && lua.endsWith(" end end"), lua);
    }

    function test_luaEscapesControlChars() {
        const lua = WF.lua({ id: "x", name: "X", image: "/x/a\nb/ink.png", sizes: 16 });
        verify(lua.includes('"/x/a\\010b/ink.png"'), lua);
    }

    function test_luaEscapesPath() {
        const lua = WF.lua({ id: "x", name: "X", image: "/x/it's \"a\" dir/ink.png", sizes: 16 });
        verify(lua.includes('"/x/it\'s \\"a\\" dir/ink.png"'), lua);
    }

    function test_choiceId() {
        compare(WF.choiceId(frames, undefined), "ink");
        compare(WF.choiceId(frames, "brush"), "brush");
        compare(WF.choiceId(frames, "none"), "none");
        compare(WF.choiceId(frames, "gone"), "ink");
    }
}

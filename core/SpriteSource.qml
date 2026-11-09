import QtQuick
import Quickshell.Io
import "lib/sprites.js" as Sp

// A mode's built sprite figures (ModeDef.workspaceSwitch.figures): reads
// <Paths.dataDir>/<figures>/index.json and the picked skin's frames.json,
// following the Switch animation settings. A settings change shows at once.
// The build step replaces the folders (a watched file that's deleted stops
// being watched, and one that didn't exist yet never was), so users call
// refresh() when it matters: at the start of each switch, on opening Look.
Item {
    id: root

    // The folder name under Paths.dataDir; "" = none.
    property string figures: ""

    readonly property string folder: figures !== "" ? Paths.dataDir + "/" + figures : ""
    property var index: null
    readonly property var pick: Sp.pickFigure(index, Settings.switchFigure, Settings.switchSkin)
    // The picked skin's folder and frames.json, or "" / null.
    readonly property string dir: pick ? folder + "/" + pick.pack + "/" + pick.skin : ""
    property var meta: null

    function parse(text) {
        try {
            return JSON.parse(text);
        } catch (e) {
            return null;
        }
    }

    function refresh() {
        if (indexView.path !== "")
            indexView.reload();
        if (framesView.path !== "")
            framesView.reload();
    }

    FileView {
        id: indexView
        path: root.folder !== "" ? root.folder + "/index.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.index = root.parse(text())
        onLoadFailed: root.index = null
    }

    FileView {
        id: framesView
        path: root.dir !== "" ? root.dir + "/frames.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.meta = root.parse(text())
        onLoadFailed: root.meta = null
        onPathChanged: if (path === "") root.meta = null
    }
}

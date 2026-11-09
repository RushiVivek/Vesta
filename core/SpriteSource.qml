import QtQuick
import Quickshell.Io
import "lib/sprites.js" as Sp

// A mode's built sprite figures (ModeDef.workspaceSwitch.figures): reads
// <Paths.dataDir>/<figures>/index.json and the picked skin's frames.json,
// following the Switch animation settings. Both files are watched, so a
// rebuild or a settings change shows on the next frame.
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

    FileView {
        path: root.folder !== "" ? root.folder + "/index.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.index = root.parse(text())
        onLoadFailed: root.index = null
    }

    FileView {
        path: root.dir !== "" ? root.dir + "/frames.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.meta = root.parse(text())
        onLoadFailed: root.meta = null
        onPathChanged: if (path === "") root.meta = null
    }
}

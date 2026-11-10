pragma Singleton
import QtQuick

// No figures built: every sprite animation draws webs only.
QtObject {
    property string dir: ""
    property var meta: null
    property var index: null
    property var pick: null
    function refresh() {}
}

pragma Singleton
import QtQuick

// No mode packs: every frame is "none", every style key Normal's default.
QtObject {
    function frame(role) { return null; }
    function style(key) { return undefined; }
    function resolved(key) { return undefined; }
}

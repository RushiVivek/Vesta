pragma Singleton
import QtQuick

// Records the names asked to play instead of playing them.
QtObject {
    property var played: []

    function play(name) {
        played = played.concat([name]);
    }
}

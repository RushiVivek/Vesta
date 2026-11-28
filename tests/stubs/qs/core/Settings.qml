pragma Singleton
import QtQuick

QtObject {
    property string normalLockTheme: ""
    property bool reduceMotion: false
    property real motionSpeed: 1
    property string switchFigure: ""
    property string switchSkin: ""
    property real switchSize: 1
    property real figureChance: 1
    property real visitChance: 0.1
    property bool modeSounds: true
    property real modeSoundVolume: 0.5
    property string barPosition: "top"
}

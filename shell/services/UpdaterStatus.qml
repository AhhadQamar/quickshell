pragma Singleton
import QtQuick
import Quickshell

// What the bar's update indicator shows. The updater (surfaces/updater, still to
// come) fills it in; until then nothing is pending and the indicator stays hidden.

Singleton {
    property bool busy: false
    property string error: ""
    property bool available: false
    property bool rebootPending: false
    property string summary: ""
    // 0..1 while it builds, -1 when there is nothing to estimate from
    property real progress: -1
}

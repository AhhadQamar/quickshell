// A tiny slot number in the corner of a pill. It fades in on hover so the bar
// stays clean at rest. Put it directly inside the pill it belongs to.

import QtQuick
import qs.core

Text {
    property bool shown: false
    property color tint: Tokens.dim

    anchors.top: parent.top
    anchors.right: parent.right
    anchors.topMargin: 3
    anchors.rightMargin: 9
    textFormat: Text.PlainText
    color: tint
    opacity: shown ? 0.9 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: Tokens.fadeMs
        }
    }

    font {
        family: Tokens.fontFamily
        pixelSize: 8
        bold: true
    }
}

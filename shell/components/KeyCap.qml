// A small key-shaped label: a key in a shortcut sheet.
import QtQuick
import qs.core

Rectangle {
    id: cap

    property string label: ""

    implicitWidth: Math.max(20, capText.implicitWidth + 12)
    implicitHeight: 20
    radius: Tokens.radiusXs
    color: Tokens.hoverFill

    Label {
        id: capText

        anchors.centerIn: parent
        text: cap.label
        opacity: 0.75
        font.pixelSize: Tokens.fsCaption
        font.bold: true
    }
}

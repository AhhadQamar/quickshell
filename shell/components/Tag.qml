// A small quiet pill with a word in it: a category of an app, a state.
import QtQuick
import qs.core

Rectangle {
    id: root

    property string text: ""

    implicitWidth: label.implicitWidth + Tokens.spaceLg * 2
    implicitHeight: 20
    radius: height / 2
    color: Tokens.fill
    border.width: 1
    border.color: Tokens.outline

    Label {
        id: label

        anchors.centerIn: parent
        text: root.text
        color: Tokens.dim
        font.pixelSize: Tokens.fsCaption
        font.weight: Font.Medium
    }
}

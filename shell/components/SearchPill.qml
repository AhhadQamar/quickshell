// The rounded search field.
import QtQuick
import qs.core

Rectangle {
    id: root

    property alias text: input.text
    property string placeholder: "Search"

    implicitHeight: Tokens.searchH
    radius: height / 2
    color: Tokens.field
    border.width: 1
    border.color: Tokens.outline

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Tokens.text
        font.family: Tokens.fontFamily
        font.pixelSize: Tokens.fsBody
    }

    Label {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholder
        color: Tokens.dim
    }
}

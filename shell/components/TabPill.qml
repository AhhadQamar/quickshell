// A small tab: a pill with a word in it. The chosen one wears the accent.
import QtQuick
import qs.core

Rectangle {
    id: root

    property string text: ""
    property bool active: false

    signal clicked

    implicitWidth: caption.implicitWidth + 2 * Tokens.spaceLg
    implicitHeight: 24
    radius: height / 2
    color: active ? Tokens.accentFill : (area.containsMouse ? Tokens.hoverFill : "transparent")
    border.width: 1
    border.color: active ? Tokens.accent : Tokens.outline

    Behavior on color {
        ColorAnimation {
            duration: Tokens.fadeMs
        }
    }

    Label {
        id: caption

        anchors.centerIn: parent
        text: root.text
        color: root.active ? Tokens.accent : Tokens.dim
        font.pixelSize: Tokens.fsChip
        font.weight: Font.Medium
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

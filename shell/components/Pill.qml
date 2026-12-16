// A small text button: a rounded outline with a short label. Use a Chip for an icon.
import QtQuick
import qs.core

Item {
    id: root

    property string text: ""
    property bool active: false
    property bool critical: false
    // A bigger one, and `solid` for the main choice: filled with the accent
    property bool large: false
    property bool solid: false
    readonly property color tone: critical ? Tokens.critical : (active ? Tokens.accent : Tokens.dim)

    signal clicked

    implicitWidth: caption.implicitWidth + (large ? 32 : 20)
    implicitHeight: large ? 30 : 22

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.solid ? Tokens.accent : root.active ? Tokens.accentFill : (area.containsMouse ? Tokens.hoverFill : Tokens.fill)
        border.width: 1
        border.color: root.active || root.critical ? root.tone : (area.containsMouse ? Tokens.outlineHi : Tokens.outline)

        Label {
            id: caption

            anchors.centerIn: parent
            width: Math.min(implicitWidth, root.width - 12)
            elide: Text.ElideRight
            text: root.text
            color: root.solid ? Tokens.surface : root.critical || root.active ? root.tone : Tokens.text
            font.pixelSize: Tokens.fsChip
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

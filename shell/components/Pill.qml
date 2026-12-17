// A small text button: a rounded outline with a short label. Use a Chip for an icon.
import QtQuick
import qs.core

Item {
    id: root

    property string text: ""
    property bool active: false
    property bool critical: false
    readonly property color tone: critical ? Tokens.critical : (active ? Tokens.accent : Tokens.dim)

    signal clicked

    implicitWidth: caption.implicitWidth + 20
    implicitHeight: 22
    opacity: enabled ? 1 : 0.4

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.active ? Tokens.accentFill : (area.containsMouse ? Tokens.hoverFill : Tokens.fill)
        border.width: 1
        border.color: root.active || root.critical ? root.tone : (area.containsMouse ? Tokens.outlineHi : Tokens.outline)

        Label {
            id: caption

            anchors.centerIn: parent
            width: Math.min(implicitWidth, root.width - 12)
            elide: Text.ElideRight
            text: root.text
            color: root.critical || root.active ? root.tone : Tokens.text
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

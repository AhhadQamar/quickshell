// An action written as plain text, with the shell's short accent underline under the
// pointer (or staying, for the chosen one of a set). `lead` marks the main one.
import QtQuick
import qs.core

Item {
    id: root

    property string text: ""
    property bool lead: false
    property bool active: false
    property bool critical: false
    // Ordinary bright text, for a name that can also be clicked
    property bool plain: false
    property real maxWidth: 220

    signal clicked

    implicitWidth: Math.min(maxWidth, caption.implicitWidth)
    // Taller than the text, so it is easy to hit
    implicitHeight: 24
    opacity: enabled ? 1 : 0.4

    Label {
        id: caption

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        elide: Text.ElideRight
        text: root.text
        color: root.critical ? Tokens.critical : root.lead || root.active ? Tokens.accent : (area.containsMouse || root.plain ? Tokens.text : Tokens.dim)
        font.pixelSize: Tokens.fsMeta
        font.weight: Font.DemiBold
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: area.containsMouse || root.active ? 12 : 0
        height: 2
        radius: 1
        color: Tokens.accent

        Behavior on width {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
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

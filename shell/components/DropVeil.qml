// Laid over a panel while something is dragged over it: an accent frame and what dropping does.
import QtQuick
import qs.core

Rectangle {
    id: root

    property bool active: false
    property string text: "Drop to download"

    radius: Tokens.stageR
    color: Qt.alpha(Tokens.accent, 0.1)
    border.width: 2
    border.color: Tokens.accent
    opacity: active ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation {
            duration: Tokens.fadeMs
        }
    }

    Label {
        anchors.centerIn: parent
        text: root.text
        color: Tokens.accent
        font.pixelSize: Tokens.fsXl
        font.bold: true
    }
}

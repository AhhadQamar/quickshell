// A tab written as a word: the chosen one wears the accent and the shell's short underline.
import QtQuick
import qs.core

Item {
    id: root

    property string text: ""
    property bool active: false

    signal clicked

    implicitWidth: caption.implicitWidth
    implicitHeight: 26

    Label {
        id: caption

        anchors.centerIn: parent
        text: root.text
        color: root.active ? Tokens.accent : (area.containsMouse ? Tokens.text : Tokens.dim)
        font.pixelSize: Tokens.fsMeta
        font.weight: Font.DemiBold

        Behavior on color {
            ColorAnimation {
                duration: Tokens.fadeMs
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.active ? 14 : 0
        height: 2
        radius: 1
        color: Tokens.accent

        Behavior on width {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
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

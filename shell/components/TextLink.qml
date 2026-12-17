// A name or an address that can also be clicked: plain text, underlined under the
// pointer. For a button use Pill.
import QtQuick
import qs.core

Item {
    id: root

    property string text: ""
    // Bright rather than dim
    property bool plain: false
    property real maxWidth: 220

    signal clicked

    implicitWidth: Math.min(maxWidth, caption.implicitWidth)
    implicitHeight: 22

    Label {
        id: caption

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        elide: Text.ElideRight
        text: root.text
        color: root.plain || area.containsMouse ? Tokens.text : Tokens.dim
        font.pixelSize: Tokens.fsMeta
        font.weight: Font.DemiBold
        font.underline: area.containsMouse
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

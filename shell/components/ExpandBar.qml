// The bar under a folded block of notifications: how many more there are, or "Show less".
// The whole width is the button.
import QtQuick
import qs.core

Rectangle {
    id: root

    property bool open: false
    property int hidden: 0

    signal clicked

    implicitHeight: 28
    radius: Tokens.rowR
    color: area.containsMouse ? Tokens.hoverFill : Tokens.fill

    Label {
        anchors.centerIn: parent
        text: root.open ? "Show less  ▴" : "Show " + root.hidden + " more  ▾"
        color: area.containsMouse ? Tokens.text : Tokens.dim
        font.pixelSize: Tokens.fsMeta
    }
    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

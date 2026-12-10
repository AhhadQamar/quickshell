// The end of the spine: the finished downloads folded into one line that opens the Done tab.
import QtQuick
import qs.core

Item {
    id: root

    property int count: 0

    signal clicked

    height: count > 0 ? 48 : 0
    visible: height > 0

    Rectangle {
        x: 24
        width: 1
        height: 24
        color: Qt.alpha(Tokens.text, 0.12)
    }
    Rectangle {
        x: 24.5 - width / 2
        y: 24 - height / 2
        width: 5
        height: 5
        radius: 2.5
        color: Qt.alpha(Tokens.text, 0.35)
    }
    Rectangle {
        x: 42
        width: parent.width - 42
        height: parent.height
        radius: Tokens.rowR + 2
        color: hover.hovered ? Tokens.well : "transparent"
    }
    Label {
        x: 56
        y: 24 - height / 2
        text: root.count + " finished"
        color: Tokens.dim
        font.pixelSize: Tokens.fsBody
    }
    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        onTapped: root.clicked()
    }
}

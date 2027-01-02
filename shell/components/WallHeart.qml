// The mark on a favourite wallpaper's card or tile.
import QtQuick
import qs.core

Rectangle {
    width: 22
    height: 22
    radius: width / 2
    color: Qt.alpha(Matugen.background, 0.85)
    border.width: 1
    border.color: Qt.alpha(Tokens.accent, 0.6)

    Label {
        anchors.centerIn: parent
        text: "♥"
        color: Tokens.accent
        font.pixelSize: Tokens.fsChip
    }
}

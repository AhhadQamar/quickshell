// One icon from core/Icons, drawn in the icon font.
import QtQuick
import qs.core

Text {
    property color tint: Tokens.dim

    textFormat: Text.PlainText
    color: tint
    font.family: Tokens.iconFont
    font.pixelSize: 16
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}

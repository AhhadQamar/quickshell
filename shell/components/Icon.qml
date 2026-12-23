// One symbol from core/Icons, drawn in the icon font. (Glyph is the other kind of icon:
// the hairline pictures drawn on a 16-unit grid, as in the status discs.)
import QtQuick
import qs.core

Text {
    property color tint: Tokens.dim

    textFormat: Text.PlainText
    color: tint
    font.family: Tokens.iconFont
    font.pixelSize: Tokens.fsXl
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}

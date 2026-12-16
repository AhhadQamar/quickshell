// The notification centre with nothing in it.
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components

ColumnLayout {
    id: root

    property bool dnd: false

    spacing: Tokens.spaceMd

    GlyphSlot {
        Layout.alignment: Qt.AlignHCenter
        size: 28
        tone: Tokens.dim
        glyph: Component {
            BellGlyph {
                dnd: root.dnd
            }
        }
    }
    Label {
        text: root.dnd ? "Do not disturb is on" : "All caught up"
        color: Tokens.dim
    }
}

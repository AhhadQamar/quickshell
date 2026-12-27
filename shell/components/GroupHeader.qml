// The line that opens a group in a list: its name, how many it holds, and a quiet button
// at the right end that acts on the whole group ("Clear"); `acted` says it was pressed.
import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    property string title: ""
    property int count: 0
    property string action: "Clear"
    // A quiet second button that folds or unfolds the group ("" = none)
    property string fold: ""

    signal acted
    signal folded

    spacing: Tokens.spaceMd

    Caption {
        text: root.title
        color: Tokens.text
    }
    Caption {
        text: root.count
    }
    Item {
        Layout.fillWidth: true
    }
    Label {
        visible: root.fold !== ""
        Layout.rightMargin: Tokens.spaceMd
        text: root.fold
        color: folding.hovered ? Tokens.text : Tokens.accent
        font.pixelSize: Tokens.fsChip

        HoverHandler {
            id: folding

            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: root.folded()
        }
    }
    Label {
        text: root.action
        color: hover.hovered ? Tokens.text : Tokens.dim
        font.pixelSize: Tokens.fsChip

        HoverHandler {
            id: hover

            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: root.acted()
        }
    }
}

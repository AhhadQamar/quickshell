// A small kicker, the question in dim text, and the answer large in the accent; what
// Enter does sits at the bottom. Give it a height and the hint goes to the bottom edge.
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property string kicker: ""
    property string question: ""
    property string answer: ""
    property string hint: ""

    spacing: Tokens.spaceSm

    Caption {
        text: root.kicker
    }

    Label {
        Layout.fillWidth: true
        text: root.question
        elide: Text.ElideRight
        color: Tokens.dim
    }

    Label {
        Layout.fillWidth: true
        text: root.answer
        elide: Text.ElideRight
        font.pixelSize: Tokens.fsDisplay
        font.weight: Font.DemiBold
        color: Tokens.accent
    }

    Item {
        Layout.fillHeight: true
    }

    Caption {
        text: root.hint
    }
}

// One entry of the clipboard history, inside a PanelRow: its plate, one line of what it
// holds, a tick when it is picked for joining, a light when it is pinned, and how long ago.
import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    property string kind: "text"
    property string thumb: ""
    property string swatch: ""
    property string text: ""
    property string age: ""
    property bool lit: false
    property bool ticked: false
    property bool pinned: false

    anchors.fill: parent
    anchors.leftMargin: Tokens.spaceMd
    anchors.rightMargin: Tokens.spaceMd
    spacing: Tokens.spaceLg

    KindPlate {
        size: 28
        kind: root.kind
        lit: root.lit
        thumb: root.thumb
        swatch: root.swatch
    }
    Label {
        Layout.fillWidth: true
        text: root.text
        elide: Text.ElideRight
        color: root.lit ? Tokens.text : Qt.alpha(Tokens.text, 0.8)
    }
    CheckGlyph {
        Layout.preferredWidth: 14
        Layout.preferredHeight: 14
        visible: root.ticked
        color: Tokens.accent
    }
    Led {
        visible: root.pinned
        on: true
        size: 5
    }
    Label {
        text: root.age
        color: Tokens.dim
        font.pixelSize: Tokens.fsChip
    }
}

// One device in the Bluetooth list: its picture, its name over what it is and how it stands.
// One you can pair carries a small tag. Right click asks to forget it.
import QtQuick
import QtQuick.Layouts
import qs.core

PanelRow {
    id: root

    property Component picture: null
    property string name: ""
    property string kind: ""
    // From BluetoothState.detailOf: "Pair", a state, a battery figure or ""
    property string detail: ""
    property bool connected: false
    property bool busy: false
    readonly property bool lit: connected || busy

    signal forgetAsked

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.spaceLg
        anchors.rightMargin: Tokens.spaceLg
        spacing: Tokens.spaceMd

        GlyphSlot {
            glyph: root.picture
            tone: root.lit ? Tokens.accent : Tokens.dim
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Label {
                Layout.fillWidth: true
                text: root.name
                elide: Text.ElideRight
                color: root.lit ? Tokens.accent : Tokens.text
            }
            Label {
                Layout.fillWidth: true
                text: [root.kind, root.detail === "Pair" ? "Nearby" : root.detail].filter(x => x !== "").join("  ·  ")
                elide: Text.ElideRight
                color: root.busy ? Tokens.accent : Tokens.dim
                font.pixelSize: Tokens.fsChip
            }
        }
        Tag {
            visible: root.detail === "Pair"
            text: root.detail
        }
        CheckGlyph {
            Layout.preferredWidth: 14
            Layout.preferredHeight: 14
            visible: root.connected && !root.busy
            color: Tokens.accent
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: root.forgetAsked()
    }
}

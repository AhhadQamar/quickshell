// The sound devices to choose from, as rows like the Wi-Fi and Bluetooth lists: picture,
// name over what it is, and a check mark on the one in use.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core

SelectList {
    id: root

    property var devices: []
    property var current: null
    // Text and picture for a node, given by the owner
    property var nameOf: node => ""
    property var kindOf: node => ""
    property var pictureOf: node => null

    signal picked(var node)

    Layout.fillWidth: true
    Layout.preferredHeight: Math.min(devices.length, 3) * (rowHeight + 2)
    rowHeight: 46
    highlight: WashHighlight {}
    model: ScriptModel {
        values: root.devices
    }

    delegate: PanelRow {
        id: row

        required property var modelData
        readonly property bool inUse: modelData === root.current

        onClicked: root.picked(modelData)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Tokens.spaceLg
            anchors.rightMargin: Tokens.spaceLg
            spacing: Tokens.spaceMd

            GlyphSlot {
                id: picture

                visible: glyph !== null
                glyph: root.pictureOf(row.modelData)
                tone: row.inUse ? Tokens.accent : Tokens.dim
            }
            // Microphones have no drawn picture
            Icon {
                visible: picture.glyph === null
                text: Icons.mic
                tint: row.inUse ? Tokens.accent : Tokens.dim
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Label {
                    Layout.fillWidth: true
                    text: root.nameOf(row.modelData)
                    elide: Text.ElideRight
                    color: row.inUse ? Tokens.accent : Tokens.text
                }
                Label {
                    Layout.fillWidth: true
                    text: root.kindOf(row.modelData)
                    elide: Text.ElideRight
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsChip
                }
            }
            CheckGlyph {
                Layout.preferredWidth: 14
                Layout.preferredHeight: 14
                visible: row.inUse
                color: Tokens.accent
            }
        }
    }
}

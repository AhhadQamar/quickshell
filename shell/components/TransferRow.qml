// One download's content: its picture, name and numbers, and how far it has got. Put it
// inside a PanelRow (the list draws the selection). The chosen row (`current`) shows its
// progress as a segmented ruler, the others as a thin line; a finished one shows none.
import QtQuick
import QtQuick.Layouts
import qs.core

Item {
    id: root

    property string name: ""
    property string meta: ""
    property real progress: 0
    // "running" | "paused" | "done"
    property string status: "running"
    property bool current: false
    // Ticked for a group action
    property bool marked: false
    // The drawn picture (a Component, one of the *Glyph files)
    property Component glyph: null
    readonly property color tone: status === "done" ? Tokens.ok : (current ? Tokens.accent : Tokens.dim)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.spaceLg
        anchors.rightMargin: Tokens.spaceLg
        spacing: Tokens.spaceLg

        Rectangle {
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            radius: 14
            color: root.marked ? Qt.alpha(Tokens.accent, Tokens.tintAlpha) : Tokens.fill
            border.width: root.marked ? 2 : 1
            border.color: root.current || root.marked ? Tokens.accent : Tokens.outline

            GlyphSlot {
                anchors.centerIn: parent
                size: 15
                glyph: root.glyph
                tone: root.tone
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Tokens.spaceMd

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spaceLg

                Label {
                    Layout.fillWidth: true
                    text: root.name
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                Label {
                    text: root.meta
                    color: root.status === "done" ? Tokens.ok : Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
            }

            Meter {
                Layout.fillWidth: true
                Layout.preferredHeight: segmented ? 10 : 2
                visible: root.status !== "done"
                segmented: root.current
                value: root.progress
                tint: root.status === "paused" ? Tokens.dim : Tokens.accent
            }
        }
    }
}

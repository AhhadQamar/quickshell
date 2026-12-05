// One row of the music lists: a marker (the number, or a play symbol on the song that is
// playing), the name, what it belongs to, and a small note at the right. Put it inside a
// PanelRow (the list draws the selection).
import QtQuick
import QtQuick.Layouts
import qs.core

Item {
    id: root

    property string title: ""
    property string sub: ""
    property string meta: ""
    property bool playing: false

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.spaceLg
        anchors.rightMargin: Tokens.spaceLg
        spacing: Tokens.spaceLg

        Icon {
            Layout.preferredWidth: 18
            text: Icons.play
            tint: Tokens.accent
            opacity: root.playing ? 1 : 0.18
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Label {
                Layout.fillWidth: true
                text: root.title
                color: root.playing ? Tokens.accent : Tokens.text
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                visible: root.sub !== ""
                text: root.sub
                color: Tokens.dim
                font.pixelSize: Tokens.fsMeta
                elide: Text.ElideRight
            }
        }

        Label {
            visible: root.meta !== ""
            text: root.meta
            color: Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }
    }
}

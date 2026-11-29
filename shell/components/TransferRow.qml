// One download. Selected rows get the accent outline and a segmented meter.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    property string name: ""
    property string meta: ""
    property real progress: 0
    property string status: "running"
    property bool selected: false
    property string icon: Icons.file
    readonly property color tone: status === "done" ? Tokens.ok : (selected ? Tokens.accent : Tokens.dim)

    implicitHeight: selected ? 70 : (status === "done" ? 48 : 52)
    radius: Tokens.rowR
    color: selected ? Tokens.rowFill : "transparent"
    border.width: 1
    border.color: selected ? Tokens.accent : "transparent"

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 12

        Rectangle {
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            radius: 14
            color: Tokens.fill
            border.width: 1
            border.color: root.selected ? Tokens.accent : Tokens.outline

            Glyph {
                anchors.centerIn: parent
                text: root.icon
                tint: root.tone
                font.pixelSize: 15
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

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
                segmented: root.selected
                value: root.progress
                tint: root.status === "paused" ? Tokens.dim : Tokens.accent
            }
        }
    }
}

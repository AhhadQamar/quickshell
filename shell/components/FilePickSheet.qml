// A list of files with ticks, taking the list's place: a title, a count line, a window of rows
// that follows the cursor, and buttons. The caller owns the data and the keys.
import QtQuick
import QtQuick.Layouts
import qs.core

Item {
    id: root

    property string title: ""
    property string sub: ""
    // [{name, length, on}]
    property var files: []
    property int cursor: 0
    property int first: 0
    property int pageRows: 9
    property string yes: "Download chosen"
    // Sizes as text, for the right-hand column (the caller formats them)
    property var sizeText: n => String(n)

    signal toggled(int index)
    signal accepted
    signal selectAll
    signal selectNone
    signal cancelled

    ColumnLayout {
        anchors.fill: parent
        spacing: 2

        Label {
            Layout.fillWidth: true
            text: root.title
            elide: Text.ElideMiddle
            font.pixelSize: Tokens.fsLg
            font.weight: Font.Medium
        }
        Label {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spaceSm
            text: root.sub
            color: Tokens.dim
        }

        Repeater {
            model: root.pageRows

            Rectangle {
                id: line

                required property int index
                readonly property int at: root.first + index
                readonly property var f: root.files[at]

                visible: f !== undefined
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? 24 : 0
                radius: 6
                color: at === root.cursor ? Tokens.hoverFill : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 10
                    spacing: Tokens.spaceMd

                    CheckGlyph {
                        Layout.preferredWidth: 14
                        Layout.preferredHeight: 14
                        color: Tokens.accent
                        opacity: line.f && line.f.on ? 1 : 0.18
                    }
                    Label {
                        Layout.fillWidth: true
                        text: line.f ? line.f.name : ""
                        elide: Text.ElideMiddle
                        color: line.f && line.f.on ? Tokens.text : Tokens.dim
                    }
                    Label {
                        text: line.f ? root.sizeText(line.f.length) : ""
                        color: Tokens.dim
                        font.pixelSize: Tokens.fsCaption + 1
                    }
                }

                TapHandler {
                    onTapped: root.toggled(line.at)
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spaceMd

            TextButton {
                compact: true
                primary: true
                text: root.yes
                onClicked: root.accepted()
            }
            TextButton {
                compact: true
                text: "All"
                onClicked: root.selectAll()
            }
            TextButton {
                compact: true
                text: "None"
                onClicked: root.selectNone()
            }
            TextButton {
                compact: true
                text: "Cancel"
                onClicked: root.cancelled()
            }
        }
    }
}

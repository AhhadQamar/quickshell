// A question that takes the list's place: a title, a sub line, a few labelled facts and up to
// three answers (the main one on Enter, a second on R, and Cancel on Esc).
import QtQuick
import QtQuick.Layouts
import qs.core

Item {
    id: root

    property string title: ""
    property string sub: ""
    // [{label, value, tone: "" | "warn" | "bad"}]
    property var lines: []
    property string yes: "OK"
    property string alt: ""

    signal accepted
    signal alternated
    signal cancelled

    function toneColor(tone: string): color {
        return tone === "bad" ? Tokens.critical : (tone === "warn" ? Tokens.warn : Tokens.text);
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Tokens.spaceSm

        Label {
            Layout.fillWidth: true
            text: root.title
            elide: Text.ElideMiddle
            font.pixelSize: Tokens.fsLg
            font.weight: Font.Medium
        }
        Label {
            Layout.fillWidth: true
            text: root.sub
            elide: Text.ElideRight
            color: Tokens.dim
        }

        Repeater {
            model: root.lines

            RowLayout {
                id: line

                required property var modelData

                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: Tokens.spaceLg

                Caption {
                    Layout.preferredWidth: 72
                    text: line.modelData.label
                }
                Label {
                    Layout.fillWidth: true
                    text: line.modelData.value
                    elide: Text.ElideMiddle
                    color: root.toneColor(line.modelData.tone)
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceMd

            Item {
                Layout.fillWidth: true
            }
            TextButton {
                text: "Cancel  Esc"
                onClicked: root.cancelled()
            }
            TextButton {
                visible: root.alt !== ""
                text: root.alt + "  R"
                onClicked: root.alternated()
            }
            TextButton {
                primary: true
                text: root.yes + "  Enter"
                onClicked: root.accepted()
            }
        }
    }
}

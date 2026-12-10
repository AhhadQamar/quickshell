// What the list says when there is nothing to list: a round icon, a title, a line of help,
// and optionally one button.
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property string glyph: ""
    property string title: ""
    property string hint: ""
    property bool bad: false
    property string button: ""

    signal pressed

    spacing: Tokens.spaceLg

    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 48
        Layout.preferredHeight: 48
        radius: 24
        color: Tokens.well
        border.width: 1
        border.color: Tokens.outline

        Icon {
            anchors.centerIn: parent
            text: root.glyph
            tint: root.bad ? Tokens.critical : Tokens.dim
            font.pixelSize: Tokens.fsXl
        }
    }
    Label {
        Layout.alignment: Qt.AlignHCenter
        text: root.title
        font.pixelSize: Tokens.fsLg
        font.bold: true
    }
    Label {
        Layout.alignment: Qt.AlignHCenter
        visible: root.hint !== ""
        text: root.hint
        color: Tokens.dim
    }
    TextButton {
        Layout.alignment: Qt.AlignHCenter
        visible: root.button !== ""
        primary: true
        text: root.button
        onClicked: root.pressed()
    }
}

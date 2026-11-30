// One choice in a list, on one line: an optional drawn picture (`glyph`, a
// Component), the title, an optional dim detail, and a check on the chosen one (which
// also gets the accent outline). The row colours its picture: accent when chosen, dim
// otherwise.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    property string text: ""
    property string detail: ""
    property Component glyph: null
    property bool selected: false
    // The keyboard is on this row
    property bool highlighted: false
    readonly property color tone: selected ? Tokens.accent : Tokens.dim

    signal clicked

    implicitHeight: 34
    radius: Tokens.rowR
    color: selected ? Tokens.rowFill : (area.pressed ? Tokens.accentFill : (area.containsMouse || highlighted ? Tokens.hoverFill : "transparent"))
    border.width: 1
    border.color: selected ? Tokens.accent : (highlighted ? Tokens.outlineHi : "transparent")

    Behavior on color {
        ColorAnimation {
            duration: Tokens.pressMs
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10

        Loader {
            id: lead

            visible: root.glyph !== null
            Layout.preferredWidth: 16
            Layout.preferredHeight: 16
            active: root.glyph !== null
            sourceComponent: root.glyph
        }
        Label {
            Layout.fillWidth: true
            text: root.text
            elide: Text.ElideRight
        }
        Label {
            visible: root.detail !== ""
            Layout.maximumWidth: 96
            text: root.detail
            elide: Text.ElideRight
            color: Tokens.dim
            font.pixelSize: Tokens.fsChip
        }
        CheckGlyph {
            Layout.preferredWidth: 14
            Layout.preferredHeight: 14
            color: Tokens.accent
            opacity: root.selected ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }
        }
    }

    Binding {
        target: lead.item
        property: "color"
        value: root.tone
        when: lead.item !== null
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

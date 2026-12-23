// A switch in quick settings: a picture, a name and a short state. Click toggles it;
// right click asks for the full panel. `cursor` marks the tile the keyboard is on.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    property alias glyph: picture.glyph
    property string icon: ""
    property string title: ""
    property string detail: ""
    property bool on: false
    property bool cursor: false

    readonly property color tone: on ? Tokens.accent : Tokens.dim

    signal toggled
    signal opened
    signal hovered

    implicitHeight: 48
    radius: Tokens.rowR
    color: on ? Tokens.accentFill : (area.containsMouse ? Tokens.hoverFill : Tokens.fill)
    border.width: 1
    border.color: cursor ? Tokens.text : (on ? Tokens.accent : Tokens.outline)

    Behavior on color {
        ColorAnimation {
            duration: Tokens.fadeMs
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.spaceLg
        anchors.rightMargin: Tokens.spaceMd
        spacing: Tokens.spaceMd

        GlyphSlot {
            id: picture

            visible: glyph !== null
            tone: root.tone
        }
        Icon {
            visible: root.icon !== ""
            text: root.icon
            tint: root.tone
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Label {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.title
                font.pixelSize: Tokens.fsMeta
                font.weight: Font.DemiBold
            }
            Caption {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.detail
            }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered()
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.opened();
            else
                root.toggled();
        }
    }
}

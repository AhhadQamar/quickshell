// A switch row in quick settings: a round badge with the picture, the name over its state,
// a switch, and a chevron to the full panel. Clicking the row flips the switch; the
// chevron or a right click opens the panel. `cursor` is where the keyboard is.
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

    Layout.fillWidth: true
    implicitHeight: 44
    radius: Tokens.rowR
    color: cursor ? Tokens.hoverFill : "transparent"

    Behavior on color {
        ColorAnimation {
            duration: Tokens.fadeMs
        }
    }

    MouseArea {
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

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.spaceSm
        anchors.rightMargin: Tokens.spaceXs
        spacing: Tokens.spaceMd

        Rectangle {
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            radius: width / 2
            color: root.on ? Tokens.accentFill : Tokens.fill

            GlyphSlot {
                id: picture

                anchors.centerIn: parent
                visible: glyph !== null
                tone: root.tone
            }
            Icon {
                anchors.centerIn: parent
                visible: root.icon !== ""
                text: root.icon
                tint: root.tone
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Label {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.title
            }
            Caption {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.detail
            }
        }

        // The switch
        Rectangle {
            Layout.preferredWidth: 30
            Layout.preferredHeight: 16
            radius: height / 2
            color: root.on ? Tokens.accent : Tokens.strongFill

            Rectangle {
                x: root.on ? parent.width - width - 2 : 2
                y: 2
                width: 12
                height: 12
                radius: width / 2
                color: root.on ? Tokens.onAccent : Tokens.dim

                Behavior on x {
                    NumberAnimation {
                        duration: Tokens.moveMs
                        easing.type: Tokens.easeMove
                    }
                }
            }
        }
        Icon {
            Layout.preferredWidth: 18
            horizontalAlignment: Text.AlignHCenter
            text: Icons.chevronRight
            tint: more.containsMouse ? Tokens.text : Tokens.dim

            MouseArea {
                id: more

                anchors.fill: parent
                anchors.margins: -Tokens.spaceSm
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.opened()
            }
        }
    }
}

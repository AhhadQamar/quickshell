// A switch tile in quick settings: a round badge with the picture, a switch and a chevron to
// the full panel along the top, then the name over its state. Clicking the tile flips the
// switch; the chevron or a right click opens the panel. `cursor` is where the keyboard is.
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
    // The panel's reveal, 0..1
    property real reveal: 1

    readonly property color tone: on ? Tokens.accent : Tokens.dim

    signal toggled
    signal opened
    signal hovered

    Layout.fillWidth: true
    // Both tiles of a row get the same width, whatever their names
    Layout.preferredWidth: 1
    implicitHeight: col.implicitHeight + 2 * Tokens.spaceMd + 4
    radius: Tokens.rowR
    color: cursor ? Tokens.hoverFill : Tokens.well
    border.width: 1
    border.color: cursor ? Tokens.outlineHi : Tokens.outline
    opacity: Math.max(0, Math.min(1, reveal * 3 - 0.5))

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

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.spaceMd + 2
        spacing: Tokens.spaceMd

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceSm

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
            Item {
                Layout.fillWidth: true
            }
            Toggle {
                on: root.on
                onClicked: root.toggled()
            }
            Icon {
                Layout.preferredWidth: 14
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
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Label {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.title
                font.weight: Font.DemiBold
            }
            Caption {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.detail
            }
        }
    }
}

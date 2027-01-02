// The player, small, at the head of the library: what plays, three buttons, and a ruler that
// shows how far it has got (click or drag it to seek). No cover. Plain values only.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    property string title: ""
    property string artist: ""
    property real progress: 0
    // "1:01 / 3:35"
    property string time: ""
    property bool hasTrack: false
    property bool playing: false

    // 0..1 along the song
    signal seek(real part)
    signal playPause
    signal prev
    signal next
    signal opened

    implicitHeight: col.implicitHeight + 2 * Tokens.spaceMd
    radius: Tokens.rowR
    color: Tokens.well
    border.width: 1
    border.color: Tokens.outline

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.spaceMd
        spacing: Tokens.spaceMd

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.spaceSm
            spacing: Tokens.spaceMd

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Label {
                    Layout.fillWidth: true
                    text: root.hasTrack ? root.title : "Nothing playing"
                    color: root.hasTrack ? Tokens.text : Tokens.dim
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Label {
                    Layout.fillWidth: true
                    text: root.hasTrack ? root.artist : "Pick something below"
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                    elide: Text.ElideRight
                }

                // The two lines lead back to the player
                TapHandler {
                    onTapped: root.opened()
                }
                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }
            }
            Chip {
                size: 28
                icon: Icons.prev
                onClicked: root.prev()
            }
            Chip {
                size: 34
                icon: root.playing ? Icons.pause : Icons.play
                active: root.playing
                onClicked: root.playPause()
            }
            Chip {
                size: 28
                icon: Icons.next
                onClicked: root.next()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.spaceSm
            Layout.rightMargin: Tokens.spaceSm
            spacing: Tokens.spaceMd

            BarRuler {
                Layout.fillWidth: true
                flat: true
                inset: 0
                fillX: root.progress * width
                markX: root.progress * width
                markOpacity: root.hasTrack ? 1 : 0

                MouseArea {
                    anchors.fill: parent
                    anchors.topMargin: -6
                    anchors.bottomMargin: -6
                    enabled: root.hasTrack
                    cursorShape: Qt.PointingHandCursor
                    onPressed: mouse => root.seek(Math.max(0, Math.min(1, mouse.x / width)))
                    onPositionChanged: mouse => {
                        if (pressed)
                            root.seek(Math.max(0, Math.min(1, mouse.x / width)));
                    }
                }
            }
            Label {
                visible: root.hasTrack
                text: root.time
                color: Tokens.dim
                font.pixelSize: Tokens.fsCaption
            }
        }
    }
}

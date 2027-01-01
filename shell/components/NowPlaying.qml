// The player of the music surface: the cover in the middle, what plays, a ruler that
// shows how far it has got (click or drag it to seek), and the transport buttons. It takes plain
// values and sends signals, so it has no idea where the music comes from.
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core

Item {
    id: root

    property string title: ""
    property string artist: ""
    property string album: ""
    property string cover: ""
    property real position: 0
    property real duration: 0
    property bool hasTrack: false
    property bool playing: false
    property bool shuffle: false
    // off | all | one
    property string repeat: "off"
    readonly property real progress: duration > 0 ? Math.min(1, position / duration) : 0

    signal seek(real sec)
    signal playPause
    signal prev
    signal next
    signal shuffleClicked
    signal repeatClicked

    function clock(sec: real): string {
        const s = Math.max(0, Math.floor(sec));
        const m = Math.floor(s / 60);
        return m + ":" + (s % 60 < 10 ? "0" : "") + (s % 60);
    }

    // The cover is a square: the lyrics lie over it, so the panel can size to it
    property real coverSize: Math.min(width, 300)

    implicitHeight: col.implicitHeight

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spaceMd

        ClippingRectangle {
            id: cover

            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: root.coverSize
            Layout.preferredHeight: root.coverSize
            radius: Tokens.rowR + 4
            color: Tokens.fill
            border.width: 1
            border.color: Tokens.outlineHi

            Image {
                anchors.fill: parent
                source: root.cover
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                // The old cover goes at once and the new one fades in when it is loaded
                opacity: status === Image.Ready ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.baseMs
                    }
                }
            }
            Label {
                anchors.centerIn: parent
                visible: root.cover === ""
                text: "♪"
                color: Tokens.dim
                font.pixelSize: 64
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceMd
            spacing: 2

            Label {
                Layout.fillWidth: true
                text: root.hasTrack ? root.title : "Nothing playing"
                horizontalAlignment: Text.AlignHCenter
                color: root.hasTrack ? Tokens.text : Tokens.dim
                font.pixelSize: Tokens.fsReadoutSm
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                visible: root.hasTrack
                horizontalAlignment: Text.AlignHCenter
                text: root.artist !== "" && root.album !== "" ? root.artist + "  ·  " + root.album : root.artist + root.album
                color: Tokens.dim
                font.pixelSize: Tokens.fsBody
                elide: Text.ElideRight
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceMd

            Label {
                text: root.clock(root.position)
                color: Tokens.dim
                font.pixelSize: Tokens.fsCaption
            }
            BarRuler {
                id: ruler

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
                    enabled: root.hasTrack && root.duration > 0
                    cursorShape: Qt.PointingHandCursor
                    onPressed: mouse => root.seek(Math.max(0, Math.min(1, mouse.x / width)) * root.duration)
                    onPositionChanged: mouse => {
                        if (pressed)
                            root.seek(Math.max(0, Math.min(1, mouse.x / width)) * root.duration);
                    }
                }
            }
            Label {
                text: root.clock(root.duration)
                color: Tokens.dim
                font.pixelSize: Tokens.fsCaption
            }
        }

        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spaceLg

            Chip {
                anchors.verticalCenter: parent.verticalCenter
                size: 28
                text: "⇄"
                active: root.shuffle
                onClicked: root.shuffleClicked()
            }
            Chip {
                anchors.verticalCenter: parent.verticalCenter
                size: 32
                icon: Icons.prev
                onClicked: root.prev()
            }
            Chip {
                anchors.verticalCenter: parent.verticalCenter
                size: 38
                icon: root.playing ? Icons.pause : Icons.play
                active: root.playing
                onClicked: root.playPause()
            }
            Chip {
                anchors.verticalCenter: parent.verticalCenter
                size: 32
                icon: Icons.next
                onClicked: root.next()
            }
            Chip {
                anchors.verticalCenter: parent.verticalCenter
                size: 28
                text: root.repeat === "one" ? "1" : "↻"
                active: root.repeat !== "off"
                onClicked: root.repeatClicked()
            }
        }
    }
}

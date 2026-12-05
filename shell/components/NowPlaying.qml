// The top of the music surface: the cover, what plays, a ruler that shows how far it has got
// (click or drag it to seek), and the transport buttons. It takes plain values and sends
// signals, so it has no idea where the music comes from.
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

    implicitHeight: 72

    RowLayout {
        anchors.fill: parent
        spacing: Tokens.spaceLg

        ClippingRectangle {
            Layout.preferredWidth: 64
            Layout.preferredHeight: 64
            Layout.alignment: Qt.AlignVCenter
            radius: Tokens.rowR
            color: Tokens.fill
            border.width: 1
            border.color: Tokens.outlineHi

            Image {
                anchors.fill: parent
                source: root.cover
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                visible: status === Image.Ready
            }
            Label {
                anchors.centerIn: parent
                visible: root.cover === ""
                text: "♪"
                color: Tokens.dim
                font.pixelSize: Tokens.fsDisplay
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Label {
                Layout.fillWidth: true
                text: root.hasTrack ? root.title : "Nothing playing"
                color: root.hasTrack ? Tokens.text : Tokens.dim
                font.pixelSize: Tokens.fsTitle
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                visible: root.hasTrack
                text: root.artist !== "" && root.album !== "" ? root.artist + "  ·  " + root.album : root.artist + root.album
                color: Tokens.dim
                font.pixelSize: Tokens.fsMeta
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Tokens.spaceXs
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
        }

        Row {
            Layout.alignment: Qt.AlignVCenter
            spacing: Tokens.spaceSm

            Chip {
                size: 26
                text: "⇄"
                active: root.shuffle
                onClicked: root.shuffleClicked()
            }
            Chip {
                size: 28
                icon: Icons.prev
                onClicked: root.prev()
            }
            Chip {
                size: 28
                icon: root.playing ? Icons.pause : Icons.play
                active: root.playing
                onClicked: root.playPause()
            }
            Chip {
                size: 28
                icon: Icons.next
                onClicked: root.next()
            }
            Chip {
                size: 26
                text: root.repeat === "one" ? "1" : "↻"
                active: root.repeat !== "off"
                onClicked: root.repeatClicked()
            }
        }
    }
}

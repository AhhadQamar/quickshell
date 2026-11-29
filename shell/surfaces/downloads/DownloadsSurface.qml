// The download center. SAMPLE DATA for now: phase 2 binds this to services/Downloads.
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.host

Surface {
    id: root

    title: "Downloads"
    preferredWidth: Tokens.stageW
    preferredHeight: Tokens.stageH

    readonly property var speedHistory: {
        var a = [];
        for (var i = 0; i < 64; i++)
            a.push(5 + 8 * Math.exp(-Math.pow((i - 26) / 9, 2)));
        return a;
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        anchors.topMargin: 20
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            spacing: 16

            Label {
                text: "Downloads"
                font.pixelSize: Tokens.fsTitle
                font.weight: Font.DemiBold
            }
            SearchPill {
                Layout.fillWidth: true
            }
            Chip {
                size: 26
                text: "?"
            }
        }

        Timeline {
            Layout.fillWidth: true
            Layout.topMargin: 12
            Layout.preferredHeight: 18
            samples: root.speedHistory
            nowIndex: 26
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 8

            Caption {
                Layout.fillWidth: true
                text: "Overall 41%"
            }
            Caption {
                text: "54 MB/s · 3 active"
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: 12
            spacing: 6

            TransferRow {
                Layout.fillWidth: true
                selected: true
                name: "ubuntu-26.04-desktop.iso"
                meta: "3.1 of 5.8 GB · 42 MB/s"
                progress: 0.54
                icon: Icons.download
            }
            TransferRow {
                Layout.fillWidth: true
                name: "lecture-07.mp4"
                meta: "212 of 640 MB · 8.4 MB/s"
                progress: 0.33
                icon: Icons.video
            }
            TransferRow {
                Layout.fillWidth: true
                status: "paused"
                name: "paper-final.pdf"
                meta: "Paused · 1.2 of 4.8 MB"
                progress: 0.25
            }
        }

        Caption {
            Layout.topMargin: 14
            Layout.bottomMargin: 6
            Layout.leftMargin: 2
            text: "Done · 1"
        }
        TransferRow {
            Layout.fillWidth: true
            status: "done"
            name: "wallpapers.zip"
            meta: "Done · 148 MB"
            icon: Icons.folder
        }

        Item {
            Layout.fillHeight: true
        }
    }
}

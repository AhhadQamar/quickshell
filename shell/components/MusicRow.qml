// One row of the music lists: a plate (the cover where there is one, dancing bars on the song
// that plays), the name, what it belongs to, and a small note at the right. Put it inside a
// PanelRow (the list draws the selection).
import QtQuick
import QtQuick.Layouts
import qs.core

Item {
    id: root

    property string title: ""
    property string sub: ""
    property string meta: ""
    // The song that is on, and whether the sound is running (the bars move only then)
    property bool playing: false
    property bool live: true
    // A row that can be stepped into has an arrow at the right
    property bool openable: false
    property string cover: ""
    // The row the cursor is on
    property bool lit: false

    signal opened

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.spaceLg
        anchors.rightMargin: Tokens.spaceLg
        spacing: Tokens.spaceLg

        // The plate: the cover, or a note; three bars dance on it while the song plays
        Rectangle {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            radius: 9
            color: Tokens.fill
            border.width: 1
            border.color: root.lit ? Tokens.accent : Tokens.outline

            Image {
                anchors.fill: parent
                anchors.margins: 3
                visible: !root.playing && status === Image.Ready
                source: root.cover
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 64
                sourceSize.height: 64
            }
            Label {
                anchors.centerIn: parent
                visible: !root.playing && root.cover === ""
                text: "♪"
                color: root.lit ? Tokens.accent : Tokens.dim
            }
            Item {
                anchors.centerIn: parent
                width: 15
                height: 14

                Repeater {
                    model: root.playing ? 3 : 0

                    Rectangle {
                        id: bar

                        required property int index

                        x: index * 6
                        width: 3
                        radius: 1.5
                        color: Tokens.accent
                        height: 4
                        anchors.bottom: parent.bottom

                        SequentialAnimation on height {
                            running: root.live && !Tokens.reduceMotion
                            loops: Animation.Infinite

                            NumberAnimation {
                                to: 14
                                duration: Tokens.ms(420 + bar.index * 110)
                                easing.type: Easing.InOutSine
                            }
                            NumberAnimation {
                                to: 4
                                duration: Tokens.ms(380 + bar.index * 90)
                                easing.type: Easing.InOutSine
                            }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Label {
                Layout.fillWidth: true
                text: root.title
                color: root.playing ? Tokens.accent : Tokens.text
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                visible: root.sub !== ""
                text: root.sub
                color: Tokens.dim
                font.pixelSize: Tokens.fsMeta
                elide: Text.ElideRight
            }
        }

        Label {
            visible: root.meta !== ""
            text: root.meta
            color: Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }
        Chip {
            visible: root.openable
            size: 24
            text: "›"
            onClicked: root.opened()
        }
    }
}

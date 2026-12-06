// The pill the on-screen display shows: a round chip with the picture, what is changing
// (and on which device) over a segmented meter, and the reading at the right end. The
// same pill serves a level (volume, brightness: the meter is the value, the reading a
// number) and a switch (the meter is full when on and empty when off, the reading a word).
// Plain values only: services/OsdState feeds it through standalone/Osd.qml.
//
// `appear` is the entrance (0 hidden, 1 in place): it rises a little, grows and fades in.
// `pulse()` gives the chip a quick swell; the window calls it on every step.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    // "volume", "brightness", "mic", "caps", "num" or "dnd"
    property string kind: "volume"
    property string title: ""
    property string detail: ""
    property string reading: ""
    // How much of the meter is lit, 0..1
    property real value: 0
    // Muted sound or a switch that is off: everything greys
    property bool dimmed: false
    // Volume past 100%: the colour says the meter has run out
    property bool over: false
    // For the speaker picture: how loud (0..1, may be more)
    property real level: 0
    // For the lock keys, which have no picture
    property string letter: ""
    property real appear: 1

    readonly property color tone: dimmed ? Tokens.dim : (over ? Tokens.critical : Tokens.accent)

    function pulse(): void {
        kick.restart();
    }

    implicitWidth: 340
    implicitHeight: 56
    radius: Tokens.barR
    color: Tokens.surface
    border.width: 1
    border.color: Tokens.outline
    opacity: Math.min(1, appear)
    scale: 0.96 + 0.04 * appear
    transform: Translate {
        y: (1 - root.appear) * 14
    }

    Component {
        id: speaker

        VolumeGlyph {
            level: root.level
            muted: root.dimmed
        }
    }

    Component {
        id: bell

        // The slash is on while do not disturb is
        BellGlyph {
            dnd: !root.dimmed
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Tokens.spaceLg
        spacing: Tokens.spaceLg

        Chip {
            id: chip

            Layout.alignment: Qt.AlignVCenter
            size: 32
            active: !root.dimmed
            underline: false
            tint: root.tone
            glyph: root.kind === "volume" ? speaker : (root.kind === "dnd" ? bell : null)
            icon: root.kind === "brightness" ? Icons.brightness : (root.kind === "mic" ? (root.dimmed ? Icons.micOff : Icons.mic) : "")
            text: root.letter
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Tokens.spaceSm

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spaceMd

                Caption {
                    text: root.title
                }
                Label {
                    Layout.fillWidth: true
                    text: root.detail
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                    elide: Text.ElideRight
                }
            }

            Meter {
                Layout.fillWidth: true
                segmented: true
                value: root.value
                tint: root.tone
            }
        }

        Label {
            Layout.preferredWidth: 52
            Layout.alignment: Qt.AlignVCenter
            horizontalAlignment: Text.AlignRight
            text: root.reading
            color: root.dimmed ? Tokens.dim : (root.over ? Tokens.critical : Tokens.text)
            font.pixelSize: Tokens.fsTitle
            font.weight: Font.DemiBold
        }
    }

    SequentialAnimation {
        id: kick

        NumberAnimation {
            target: chip
            property: "scale"
            to: 1.14
            duration: Tokens.pressMs
        }
        NumberAnimation {
            target: chip
            property: "scale"
            to: 1
            duration: Tokens.popMs
            easing.type: Tokens.easePop
        }
    }
}

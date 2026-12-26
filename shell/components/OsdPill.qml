// What the on-screen display shows, drawn flat (the box around it is the bar's own outline,
// see host/OsdDrop): what is changing (and on which device), the reading at the right end,
// and under them the ruler as a meter. The same serves a level (volume, brightness) and a
// switch (the needle at the far end when on, at the start when off). The lock keys are the
// exception: a single line of chip, name, a short ruler and the state.
// Plain values only: host/OsdDrop feeds it from services/OsdState.
//
// `pulse()` gives the reading a quick swell; the host calls it on every step.
import QtQuick
import QtQuick.Layouts
import qs.core

Item {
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
    // Caps and Num Lock: the letter in the chip
    property string letter: ""
    readonly property bool lock: kind === "caps" || kind === "num"
    readonly property color tone: dimmed ? Tokens.dim : (over ? Tokens.critical : Tokens.accent)

    function pulse(): void {
        kick.restart();
    }

    implicitWidth: lock ? 260 : 320
    implicitHeight: col.implicitHeight

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spaceLg

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceLg

            OsdChip {
                size: root.lock ? 24 : 36
                kind: root.kind
                level: root.value
                off: root.dimmed
                letter: root.letter
                tint: root.tone
            }
            // The name over the device; alone, it sits in the middle of the chip
            ColumnLayout {
                Layout.fillWidth: !root.lock
                spacing: 1

                Label {
                    Layout.fillWidth: true
                    text: root.title
                    elide: Text.ElideRight
                    font.pixelSize: root.lock ? Tokens.fsMeta : Tokens.fsLg
                    font.weight: Font.DemiBold
                }
                Label {
                    Layout.fillWidth: true
                    visible: root.detail !== ""
                    text: root.detail
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                    elide: Text.ElideRight
                }
            }
            // The lock keys: the ruler in the line itself, its needle crossing as the key flips
            BarRuler {
                visible: root.lock
                Layout.fillWidth: true
                flat: true
                inset: 1
                glide: false
                tall: 1.6
                fillStrength: 1
                tint: root.tone
                fillX: root.value > 0 ? Math.min(1, root.value) * width : -1
                markX: Math.max(1, Math.min(1, root.value) * width)
            }
            Label {
                id: number

                Layout.minimumWidth: root.lock ? 24 : 0
                horizontalAlignment: Text.AlignRight

                text: root.reading
                color: root.dimmed ? Tokens.dim : (root.over ? Tokens.critical : Tokens.text)
                font.pixelSize: root.lock ? Tokens.fsMeta : Tokens.fsHero
                font.weight: Font.DemiBold
                font.features: {
                    "tnum": 1
                }
                transformOrigin: Item.Right
            }
        }

        // The shell's ruler as the meter, its needle at the value
        BarRuler {
            visible: !root.lock
            Layout.fillWidth: true
            flat: true
            inset: 1
            glide: false
            tall: 2.2
            fillStrength: 1
            tint: root.tone
            fillX: root.value > 0 ? Math.min(1, root.value) * width : -1
            markX: Math.max(1, Math.min(1, root.value) * width)
        }
    }

    SequentialAnimation {
        id: kick

        NumberAnimation {
            target: number
            property: "scale"
            to: 1.1
            duration: Tokens.pressMs
        }
        NumberAnimation {
            target: number
            property: "scale"
            to: 1
            duration: Tokens.popMs
            easing.type: Tokens.easePop
        }
    }
}

// The one big control of a sound tab: a round mute button, the level in large figures over
// the device's name, and the ruler under them. Plain values only; it says what was done.
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property Component glyph: null
    property string icon: ""
    property string name: ""
    property real level: 0
    property bool muted: false

    signal mutePressed
    signal moved(real value)

    spacing: Tokens.spaceXl

    onMutedChanged: swell.restart()

    SequentialAnimation {
        id: swell

        NumberAnimation {
            target: figure
            property: "scale"
            to: 0.94
            duration: Tokens.pressMs
        }
        NumberAnimation {
            target: figure
            property: "scale"
            to: 1
            duration: Tokens.popMs
            easing.type: Tokens.easePop
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceXl

        Chip {
            size: 48
            active: !root.muted
            underline: false
            glyph: root.glyph
            icon: root.icon
            onClicked: root.mutePressed()
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Label {
                id: figure

                transformOrigin: Item.Left
                text: root.muted ? "Muted" : Math.round(root.level * 100) + "%"
                color: root.muted ? Tokens.dim : Tokens.text
                font.pixelSize: Tokens.fsDisplay
                font.weight: Font.DemiBold
                font.features: {
                    "tnum": 1
                }
            }
            Label {
                Layout.fillWidth: true
                text: root.name
                elide: Text.ElideRight
                color: Tokens.dim
                font.pixelSize: Tokens.fsMeta
            }
        }
    }
    Slider {
        Layout.fillWidth: true
        bold: true
        opacity: root.muted ? 0.45 : 1
        value: root.level
        onMoved: v => root.moved(v)
    }
}

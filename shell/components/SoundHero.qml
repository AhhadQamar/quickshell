// The one big control of a sound tab, centred round its figure: the device's picture and
// name, the level very large, the ruler, then mute and a few levels to jump to.
// Plain values only; it says what was done.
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

    spacing: Tokens.spaceLg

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
        Layout.alignment: Qt.AlignHCenter
        Layout.maximumWidth: root.width
        spacing: Tokens.spaceMd

        GlyphSlot {
            visible: root.glyph !== null
            glyph: root.glyph
            tone: root.muted ? Tokens.dim : Tokens.accent
        }
        Icon {
            visible: root.icon !== ""
            text: root.icon
            tint: root.muted ? Tokens.dim : Tokens.accent
        }
        Label {
            Layout.fillWidth: true
            text: root.name
            elide: Text.ElideRight
            color: Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }
    }
    Label {
        id: figure

        Layout.alignment: Qt.AlignHCenter
        text: root.muted ? "Muted" : Math.round(root.level * 100) + "%"
        color: root.muted ? Tokens.dim : Tokens.text
        font.pixelSize: Tokens.fsDisplay * 1.6
        font.weight: Font.DemiBold
        font.features: {
            "tnum": 1
        }
    }
    Slider {
        Layout.fillWidth: true
        bold: true
        opacity: root.muted ? 0.45 : 1
        value: root.level
        onMoved: v => root.moved(v)
    }
    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: Tokens.spaceMd

        Pill {
            text: root.muted ? "Unmute" : "Mute"
            active: root.muted
            onClicked: root.mutePressed()
        }
        Repeater {
            model: [25, 50, 75, 100]

            Pill {
                required property int modelData

                text: modelData + "%"
                active: !root.muted && Math.round(root.level * 100) === modelData
                onClicked: root.moved(modelData / 100)
            }
        }
    }
}

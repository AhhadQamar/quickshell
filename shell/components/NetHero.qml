// The network in use, at the head of the Wi-Fi tab: its picture, name and signal, the
// ruler as a signal meter, what is moving over it, its address, and what can be done.
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property string name: ""
    property int strength: 0
    property string detail: ""
    property string speed: ""
    property string address: ""
    property bool saved: false
    property bool busy: false

    signal copyAddress
    signal forget
    signal disconnect

    spacing: Tokens.spaceMd

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceXl

        IconPlate {
            plate: 44
            round: true
            glowReach: 8
            glyph: Component {
                NetGlyph {
                    kind: "wifi"
                    strength: root.strength
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceXs

            Label {
                Layout.fillWidth: true
                text: root.name
                elide: Text.ElideRight
                font.pixelSize: Tokens.fsTitle
                font.weight: Font.DemiBold
            }
            Caption {
                text: root.detail
            }
        }
        Label {
            text: root.strength + "%"
            color: Tokens.accent
            font.pixelSize: Tokens.fsHero
            font.weight: Font.DemiBold
        }
    }

    BarRuler {
        Layout.fillWidth: true
        flat: true
        inset: 1
        fillX: root.strength / 100 * width
        markX: fillX
    }

    RowLayout {
        Layout.fillWidth: true

        Label {
            Layout.fillWidth: true
            text: root.speed
            color: Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }
        // Click the address to copy it
        TextAction {
            visible: root.address !== ""
            text: root.address
            onClicked: root.copyAddress()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceXl

        Item {
            Layout.fillWidth: true
        }
        TextAction {
            visible: root.saved
            text: "Forget"
            enabled: !root.busy
            onClicked: root.forget()
        }
        TextAction {
            text: "Disconnect"
            lead: true
            enabled: !root.busy
            onClicked: root.disconnect()
        }
    }
}

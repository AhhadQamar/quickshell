// The card for a package (or for the package index): what it is, a line of facts, what it
// does, and the things that can be done with it, as quiet lines that light up under the
// pointer. The surface gives it `card` (see Pkgs.card) and does what a line asks.
//   card = { kicker, name, meta, tags, body, actions: [{ name, id }] }
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property var card: ({})

    signal triggered(var action)

    spacing: Tokens.spaceSm

    Caption {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: root.card.kicker ?? ""
    }
    Label {
        Layout.fillWidth: true
        text: root.card.name ?? ""
        elide: Text.ElideRight
        font.pixelSize: Tokens.fsHero
        font.weight: Font.DemiBold
    }
    Label {
        Layout.fillWidth: true
        visible: text !== ""
        text: root.card.meta ?? ""
        elide: Text.ElideRight
        color: Tokens.dim
        font.pixelSize: Tokens.fsChip
    }
    // Facts about it: licence, unfree, broken, already in home.nix
    Flow {
        Layout.fillWidth: true
        Layout.topMargin: Tokens.spaceXs
        visible: (root.card.tags ?? []).length > 0
        spacing: Tokens.spaceSm

        Repeater {
            model: root.card.tags ?? []

            Tag {
                required property string modelData

                text: modelData
            }
        }
    }
    Label {
        Layout.fillWidth: true
        Layout.topMargin: Tokens.spaceXs
        visible: text !== ""
        text: root.card.body ?? ""
        // A whole number of pixels: a fractional line height puts everything below it on a
        // fractional row
        lineHeight: Math.round(font.pixelSize * 1.35)
        lineHeightMode: Text.FixedHeight
        wrapMode: Text.WordWrap
        maximumLineCount: 3
        elide: Text.ElideRight
        color: Tokens.dim
        font.pixelSize: Tokens.fsMeta
    }
    Item {
        Layout.fillHeight: true
    }
    ActionList {
        Layout.fillWidth: true
        model: root.card.actions ?? []
        onTriggered: action => root.triggered(action)
    }
}

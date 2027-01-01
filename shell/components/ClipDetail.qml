// The right pane of the clipboard: the entry in full, what it is, what can be done with its
// kind, and the buttons every entry has. Plain values only; it says what was pressed.
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property string kind: "text"
    property string text: ""
    property string image: ""
    property bool revealed: false
    property var notations: []
    // [{ name, value }]: size or length, where from, when
    property var facts: []
    property string title: ""
    property string thumb: ""
    // What this kind of entry offers: [{ id, label }]
    property var actions: []
    property bool canPin: false
    property bool pinned: false
    // Rows ticked for joining; the buttons then act on all of them
    property int ticked: 0
    property string note: ""
    property bool noteBad: false

    signal picked(string id)
    signal pinPressed
    signal copyPressed
    signal pastePressed
    signal removePressed

    spacing: Tokens.spaceMd

    // What it is, before what it says
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceLg

        KindPlate {
            size: 32
            lit: true
            kind: root.kind
            thumb: root.thumb
            swatch: root.text.trim()
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Label {
                Layout.fillWidth: true
                text: root.title
                font.weight: Font.DemiBold
            }
            Label {
                Layout.fillWidth: true
                visible: root.note !== ""
                text: root.note
                color: root.noteBad ? Tokens.critical : Tokens.accent
                elide: Text.ElideRight
                font.pixelSize: Tokens.fsMeta
            }
        }
    }
    EntryPreview {
        Layout.fillWidth: true
        Layout.fillHeight: true
        kind: root.kind
        text: root.text
        image: root.image
        revealed: root.revealed
        notations: root.notations
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceSm
        visible: root.facts.length > 0

        Repeater {
            model: root.facts

            delegate: FactTile {
                required property var modelData

                name: modelData.name
                value: modelData.value
            }
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: Tokens.spaceSm
        visible: root.ticked === 0 && (root.actions.length > 0 || root.canPin)

        Repeater {
            model: root.actions

            delegate: Pill {
                required property var modelData

                text: modelData.label
                onClicked: root.picked(modelData.id)
            }
        }
        // Kept for good, outside the history's size limit
        Pill {
            visible: root.canPin
            text: root.pinned ? "Unpin" : "Pin"
            active: root.pinned
            onClicked: root.pinPressed()
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceSm

        TextButton {
            glyph: Icons.trash
            text: root.ticked > 0 ? "Delete " + root.ticked : "Delete"
            onClicked: root.removePressed()
        }
        Item {
            Layout.fillWidth: true
        }
        TextButton {
            glyph: Icons.copy
            primary: root.ticked > 0
            text: root.ticked > 0 ? "Join " + root.ticked : "Copy"
            onClicked: root.copyPressed()
        }
        TextButton {
            visible: root.ticked === 0
            primary: true
            glyph: Icons.paste
            text: "Paste"
            onClicked: root.pastePressed()
        }
    }
}

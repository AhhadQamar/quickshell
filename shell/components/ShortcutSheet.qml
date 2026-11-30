// The shortcut sheet. Shortcuts are never shown all the time: a surface has a "?"
// chip, and while it is on the surface shows this instead of its content.
// One row per shortcut: the keys as caps, and what they do beside them.
import QtQuick
import qs.core

Column {
    id: root

    // [{ "k": ["←", "→"], "d": "Volume" }, ...]
    property var shortcuts: []

    spacing: Tokens.spaceSm

    Repeater {
        model: root.shortcuts

        delegate: Row {
            required property var modelData

            spacing: Tokens.spaceLg

            Row {
                width: 76
                spacing: 3

                Repeater {
                    model: modelData.k

                    delegate: KeyCap {
                        required property string modelData

                        label: modelData
                    }
                }
            }

            Label {
                height: 20
                verticalAlignment: Text.AlignVCenter
                text: modelData.d
                opacity: 0.8
                font.pixelSize: Tokens.fsMeta
            }
        }
    }
}

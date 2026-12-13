// The few things you can do, as a row of buttons under a list.
//   actions: [{ id, label, kind: "" | "primary" | "danger", armed, enabled }]
// An armed action says "Press again": it needs a second press, and the owner clears it.
import QtQuick
import qs.core

Row {
    id: root

    property var actions: []

    signal triggered(string id)

    spacing: Tokens.spaceSm

    Repeater {
        model: root.actions

        delegate: TextButton {
            required property var modelData

            visible: modelData.enabled !== false
            compact: true
            primary: modelData.kind === "primary"
            danger: modelData.kind === "danger" || modelData.armed === true
            text: modelData.armed === true ? "Press again" : modelData.label
            onClicked: root.triggered(modelData.id)
        }
    }
}

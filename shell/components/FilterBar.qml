// A row of filter pills (each with its count) and, at the right end, the clear switch. It only
// says what was pressed: the filter picked, "clear" asked for.
import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    // [{ "id": "all", "label": "All" }, ...]
    property var filters: []
    property string current: ""
    // { id: how many }
    property var counts: ({})
    // The clear switch asks "Sure?" until it is pressed again
    property bool armed: false

    signal picked(string id)
    signal clearPressed

    spacing: Tokens.spaceSm

    Repeater {
        model: root.filters

        delegate: Pill {
            required property var modelData

            active: root.current === modelData.id
            text: modelData.label + (root.counts[modelData.id] > 0 ? "  " + root.counts[modelData.id] : "")
            onClicked: root.picked(modelData.id)
        }
    }
    Item {
        Layout.fillWidth: true
    }
    Pill {
        text: root.armed ? "Sure?" : "Clear"
        critical: root.armed
        onClicked: root.clearPressed()
    }
}

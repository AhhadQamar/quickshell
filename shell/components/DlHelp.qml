// The shortcut sheet of the downloads panel: the groups in two balanced columns.
import QtQuick
import qs.core

Item {
    id: root

    // [{ "title": "Choose", "items": [{ "k": [...], "d": "..." }] }, ...]
    property var groups: []
    // The first group that goes in the right column: the columns end up about as long as each other
    readonly property int split: {
        const size = g => g.items.length + 2;
        const total = groups.reduce((a, g) => a + size(g), 0);
        let acc = 0;
        for (let i = 0; i < groups.length; i++) {
            if (acc + size(groups[i]) / 2 > total / 2)
                return i;
            acc += size(groups[i]);
        }
        return groups.length;
    }
    readonly property real colW: (width - Tokens.spaceXl * 2) / 2

    Row {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.topMargin: Tokens.spaceSm
        spacing: Tokens.spaceXl * 2

        Column {
            spacing: Tokens.spaceLg

            Repeater {
                model: root.groups.slice(0, root.split)

                DlHelpGroup {
                    required property var modelData

                    width: root.colW
                    title: modelData.title
                    items: modelData.items
                }
            }
        }
        Column {
            spacing: Tokens.spaceLg

            Repeater {
                model: root.groups.slice(root.split)

                DlHelpGroup {
                    required property var modelData

                    width: root.colW
                    title: modelData.title
                    items: modelData.items
                }
            }
        }
    }
}

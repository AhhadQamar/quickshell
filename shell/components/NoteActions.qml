// The buttons under a notification: the ones its app gave it, a "Copy 482913" when there is
// a code in it, and "Open link" when there is a link. It only says which was pressed.
import QtQuick
import qs.core

Flow {
    id: root

    // The app's buttons: a list of { id, text }; give an empty list when the app has taken
    // the notification back and they would do nothing
    property var actions: []
    property string code: ""
    property string link: ""

    signal invoked(string id)
    signal copyCode
    signal openLink

    // Toast buttons: bigger, and sharing the width evenly (four go two by two)
    property bool large: false
    readonly property var shownActions: actions.filter(a => a.text !== "" || a.id !== "default")
    readonly property int count: shownActions.length + (code !== "" ? 1 : 0) + (link !== "" ? 1 : 0)
    readonly property int columns: count === 4 ? 2 : Math.max(1, Math.min(3, count))
    readonly property real cell: Math.floor((width - (columns - 1) * spacing) / columns)

    spacing: large ? Tokens.spaceMd : Tokens.spaceSm

    Repeater {
        // A "default" action with no label is what clicking the card does
        model: root.shownActions

        delegate: Pill {
            required property var modelData
            required property int index

            large: root.large
            solid: root.large && index === 0
            width: root.large ? root.cell : implicitWidth

            text: modelData.text || modelData.id
            onClicked: root.invoked(modelData.id)
        }
    }
    Pill {
        large: root.large
        width: root.large ? root.cell : implicitWidth
        visible: root.code !== ""
        text: "Copy " + root.code
        onClicked: root.copyCode()
    }
    Pill {
        large: root.large
        width: root.large ? root.cell : implicitWidth
        visible: root.link !== ""
        text: "Open link"
        onClicked: root.openLink()
    }
}

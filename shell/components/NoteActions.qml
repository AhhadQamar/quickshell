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

    readonly property var shownActions: actions.filter(a => a.text !== "" || a.id !== "default")
    readonly property int count: shownActions.length + (code !== "" ? 1 : 0) + (link !== "" ? 1 : 0)

    spacing: Tokens.spaceXl + Tokens.spaceXs

    Repeater {
        // A "default" action with no label is what clicking the card does
        model: root.shownActions

        delegate: TextAction {
            required property var modelData
            required property int index

            lead: index === 0
            maxWidth: root.width
            text: modelData.text || modelData.id
            onClicked: root.invoked(modelData.id)
        }
    }
    TextAction {
        visible: root.code !== ""
        text: "Copy " + root.code
        onClicked: root.copyCode()
    }
    TextAction {
        visible: root.link !== ""
        text: "Open link"
        onClicked: root.openLink()
    }
}

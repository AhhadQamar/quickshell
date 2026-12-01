// The top row of a panel: a title and a short status on the left; on the right the
// panel's own buttons (put them inside this item) and the "?" chip that shows the
// shortcuts. Every panel opens with one, so they all start the same way.
import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    property string title: ""
    property string status: ""
    property color statusColor: Tokens.dim
    property bool helpOn: false
    default property alias actions: actionRow.data

    signal helpToggled

    Layout.fillWidth: true
    Layout.preferredHeight: Tokens.headerH
    spacing: Tokens.spaceMd

    Label {
        text: root.title
        font.pixelSize: Tokens.fsTitle
        font.weight: Font.DemiBold
    }
    Caption {
        visible: root.status !== ""
        text: root.status
        color: root.statusColor
    }
    Item {
        Layout.fillWidth: true
    }
    Row {
        id: actionRow

        spacing: Tokens.spaceSm
    }
    Chip {
        size: 26
        text: "?"
        active: root.helpOn
        onClicked: root.helpToggled()
    }
}

// A section's name, a thin line running on from it, then its value and actions.
import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    property string text: ""
    default property alias trailing: extra.data

    Layout.fillWidth: true
    spacing: Tokens.spaceMd

    Caption {
        text: root.text
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        height: 1
        color: Tokens.trackThin
    }
    RowLayout {
        id: extra

        spacing: Tokens.spaceXl
    }
}

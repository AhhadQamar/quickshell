// One fact about something, on a small tile: what it is, and under it the value.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    property string name: ""
    property string value: ""

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: lines.implicitHeight + 2 * Tokens.spaceSm
    radius: Tokens.rowR
    color: Tokens.fill

    ColumnLayout {
        id: lines

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Tokens.spaceMd
        anchors.rightMargin: Tokens.spaceMd
        spacing: 1

        Caption {
            text: root.name
        }
        Label {
            Layout.fillWidth: true
            text: root.value
            elide: Text.ElideRight
            font.pixelSize: Tokens.fsMeta
            font.weight: Font.DemiBold
        }
    }
}

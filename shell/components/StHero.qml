// The big number of the screen time panel: the total for the period, what it means (the goal
// or the daily average), how it compares with the one before, and what is on screen right now.
import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    property string total: ""
    property string sub: ""
    property bool over: false
    property string delta: ""
    property color deltaColor: Tokens.dim
    // The window in front right now, if the period is today
    property string nowName: ""
    property string nowTitle: ""

    spacing: Tokens.spaceXl

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        Label {
            text: root.total
            font.pixelSize: Tokens.fsDisplay
            font.weight: Font.DemiBold
            color: root.over ? Tokens.critical : Tokens.text
        }
        Label {
            Layout.fillWidth: true
            text: root.sub
            elide: Text.ElideRight
            color: root.over ? Tokens.critical : Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }
        Label {
            Layout.fillWidth: true
            visible: root.delta !== ""
            text: root.delta
            elide: Text.ElideRight
            color: root.deltaColor
            font.pixelSize: Tokens.fsChip
        }
    }

    Rectangle {
        visible: root.nowName !== ""
        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: 220
        implicitWidth: Math.min(220, nowCol.implicitWidth + 2 * Tokens.spaceLg)
        implicitHeight: nowCol.implicitHeight + 2 * Tokens.spaceMd
        radius: Tokens.rowR
        color: Tokens.well

        Column {
            id: nowCol

            anchors.centerIn: parent
            width: parent.width - 2 * Tokens.spaceLg

            Caption {
                width: parent.width
                text: "On screen now"
                elide: Text.ElideRight
            }
            Label {
                width: parent.width
                text: root.nowName
                elide: Text.ElideRight
                font.weight: Font.Medium
            }
            Label {
                width: parent.width
                visible: root.nowTitle !== ""
                text: root.nowTitle
                elide: Text.ElideRight
                color: Tokens.dim
                font.pixelSize: Tokens.fsChip
            }
        }
    }
}

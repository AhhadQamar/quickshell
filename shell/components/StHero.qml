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
    // How far through the daily goal (0..1), -1 for no goal to show
    property real goalFrac: -1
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
            font.pixelSize: Tokens.fsHuge
            font.weight: Font.DemiBold
            font.letterSpacing: -1
            color: root.over ? Tokens.critical : Tokens.text
        }
        Label {
            Layout.fillWidth: true
            text: root.sub
            elide: Text.ElideRight
            color: root.over ? Tokens.critical : Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceSm
            Layout.bottomMargin: Tokens.spaceSm
            Layout.maximumWidth: 260
            visible: root.goalFrac >= 0
            implicitHeight: 4
            radius: 2
            color: Tokens.trackLine

            Rectangle {
                width: parent.width * Math.max(0.01, Math.min(1, root.goalFrac))
                height: parent.height
                radius: 2
                color: root.over ? Tokens.critical : Tokens.accent

                Behavior on width {
                    NumberAnimation {
                        duration: Tokens.moveMs
                        easing.type: Tokens.easeMove
                    }
                }
            }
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

    // What is in front right now. Its width comes from the words' natural widths, not from the
    // box (the words are sized by the box, so asking the column would be circular).
    Rectangle {
        id: nowBox

        visible: root.nowName !== ""
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: Math.min(220, Math.max(nowCap.implicitWidth, nowApp.implicitWidth, nowWin.implicitWidth) + 2 * Tokens.spaceLg)
        implicitHeight: nowCol.implicitHeight + 2 * Tokens.spaceMd
        radius: Tokens.rowR
        color: Tokens.well

        Column {
            id: nowCol

            anchors.centerIn: parent
            width: nowBox.width - 2 * Tokens.spaceLg

            Caption {
                id: nowCap

                width: parent.width
                text: "On screen now"
                elide: Text.ElideRight
            }
            Label {
                id: nowApp

                width: parent.width
                text: root.nowName
                elide: Text.ElideRight
                font.weight: Font.Medium
            }
            Label {
                id: nowWin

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

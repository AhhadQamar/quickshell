// A wrapping row of small pills to choose from. Each entry is
// { "text": "25 min", "state": "" | "on" | "done" | "off" }: "on" is the chosen one
// (accent), "done" carries a tick, "off" is dimmed.
import QtQuick
import qs.core

Flow {
    id: root

    property var model: []

    signal picked(int index)

    spacing: Tokens.spaceSm

    Repeater {
        model: root.model

        Rectangle {
            id: chip

            required property int index
            required property var modelData
            readonly property bool on: modelData.state === "on"

            implicitWidth: row.implicitWidth + Tokens.spaceXl
            implicitHeight: 26
            radius: height / 2
            color: on ? Tokens.accentFill : (area.containsMouse ? Tokens.hoverFill : Tokens.fill)
            border.width: 1
            border.color: on ? Tokens.accent : Tokens.outline
            opacity: modelData.state === "off" ? 0.55 : 1

            Behavior on color {
                ColorAnimation {
                    duration: Tokens.pressMs
                }
            }

            Row {
                id: row

                anchors.centerIn: parent
                spacing: Tokens.spaceXs + 1

                CheckGlyph {
                    visible: chip.modelData.state === "done"
                    width: 10
                    height: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: Tokens.ok
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: chip.modelData.text
                    font.pixelSize: Tokens.fsMeta
                    color: chip.on ? Tokens.accent : Tokens.text
                }
            }

            MouseArea {
                id: area

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(chip.index)
            }
        }
    }
}

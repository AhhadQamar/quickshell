// A row of small tabs: the chosen one is tinted and outlined in the accent.
import QtQuick
import qs.core

Row {
    id: root

    property var labels: []
    property int selected: 0

    signal picked(int index)

    spacing: Tokens.spaceXs

    Repeater {
        model: root.labels

        delegate: Rectangle {
            id: tab

            required property string modelData
            required property int index
            readonly property bool on: root.selected === index

            height: 26
            width: tabText.implicitWidth + 20
            radius: height / 2
            antialiasing: true
            scale: tabTap.pressed ? 0.94 : 1
            color: on ? Qt.alpha(Tokens.accent, Tokens.tintAlpha) : (tabHover.hovered ? Tokens.hoverFill : "transparent")
            border.width: 1
            border.color: on ? Qt.alpha(Tokens.accent, 0.6) : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: Tokens.fadeMs
                }
            }
            Behavior on border.color {
                ColorAnimation {
                    duration: Tokens.fadeMs
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: Tokens.pressMs
                    easing.type: Tokens.easePress
                }
            }

            Label {
                id: tabText

                anchors.centerIn: parent
                text: tab.modelData
                color: tab.on ? Tokens.accent : (tabHover.hovered ? Tokens.text : Tokens.dim)
                font.pixelSize: Tokens.fsChip
                font.bold: tab.on

                Behavior on color {
                    ColorAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }

            TapHandler {
                id: tabTap

                onTapped: root.picked(tab.index)
            }
            HoverHandler {
                id: tabHover

                cursorShape: Qt.PointingHandCursor
            }
        }
    }
}

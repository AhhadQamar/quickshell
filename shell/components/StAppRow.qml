// One app of the screen time panel: a letter in its category's colour, its name and time, and
// how much of the busiest app it is. Open, it lists the windows behind it.
import QtQuick
import qs.core

Item {
    id: root

    property string letter: ""
    property string name: ""
    property string time: ""
    property string share: ""
    property string category: ""
    property real frac: 0
    property color tint: Tokens.accent
    // Where the keys are
    property bool current: false
    // [{ title, time }]; shown only while `open`
    property var titles: []
    property int hidden: 0
    property bool open: false

    signal clicked

    implicitHeight: head.height + (open ? list.implicitHeight + Tokens.spaceSm : 0)
    clip: true

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Tokens.resizeMs
            easing.type: Tokens.easeMove
        }
    }

    Rectangle {
        anchors.fill: head
        radius: Tokens.rowR
        color: root.current ? Tokens.rowFill : (tap.hovered ? Tokens.hoverFill : "transparent")

        Behavior on color {
            ColorAnimation {
                duration: Tokens.fadeMs
            }
        }
    }

    Rectangle {
        visible: root.current
        x: 0
        y: 10
        width: 2
        height: 20
        radius: 1
        color: Tokens.accent
    }

    Item {
        id: head

        width: parent.width
        height: 40

        Rectangle {
            id: disc

            x: Tokens.spaceMd
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            height: 26
            radius: 13
            color: Qt.alpha(root.tint, 0.2)

            Label {
                anchors.centerIn: parent
                text: root.letter
                color: root.tint
                font.pixelSize: Tokens.fsMeta
                font.weight: Font.DemiBold
            }
        }
        Column {
            anchors.left: disc.right
            anchors.leftMargin: Tokens.spaceLg
            anchors.right: times.left
            anchors.rightMargin: Tokens.spaceLg
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Row {
                width: parent.width
                spacing: Tokens.spaceMd

                Label {
                    id: nameText

                    width: Math.min(implicitWidth, parent.width - (catText.visible ? catText.implicitWidth + Tokens.spaceMd : 0))
                    text: root.name
                    elide: Text.ElideRight
                }
                Label {
                    id: catText

                    visible: root.category !== ""
                    anchors.verticalCenter: nameText.verticalCenter
                    text: root.category
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsCaption
                }
            }
            // The one under the keys gets the shell's ruler; the others a hairline
            Item {
                width: parent.width
                height: 10

                Rectangle {
                    visible: !root.current
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 2
                    radius: 1
                    color: Tokens.trackLine

                    Rectangle {
                        width: parent.width * Math.max(0.02, Math.min(1, root.frac))
                        height: parent.height
                        radius: 1
                        color: root.tint

                        Behavior on width {
                            NumberAnimation {
                                duration: Tokens.moveMs
                                easing.type: Tokens.easeMove
                            }
                        }
                    }
                }
                ProgressRule {
                    visible: root.current
                    anchors.fill: parent
                    value: Math.max(0.02, Math.min(1, root.frac))
                    lens: 6
                    lit: Qt.alpha(root.tint, 0.85)
                    markColor: root.tint
                }
            }
        }
        Row {
            id: times

            anchors.right: parent.right
            anchors.rightMargin: Tokens.spaceMd
            anchors.verticalCenter: parent.verticalCenter
            spacing: Tokens.spaceMd

            Label {
                text: root.share
                color: Tokens.dim
                font.pixelSize: Tokens.fsChip
                anchors.verticalCenter: parent.verticalCenter
            }
            Label {
                text: root.time
                font.weight: Font.Medium
                width: 52
                horizontalAlignment: Text.AlignRight
            }
        }
    }

    Column {
        id: list

        y: head.height
        x: Tokens.spaceMd + 26 + Tokens.spaceLg
        width: parent.width - x - Tokens.spaceMd
        spacing: 2
        opacity: root.open ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }

        Repeater {
            model: root.titles

            delegate: Item {
                required property var modelData

                width: list.width
                height: 20

                Label {
                    anchors.left: parent.left
                    anchors.right: t.left
                    anchors.rightMargin: Tokens.spaceLg
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData.title
                    elide: Text.ElideRight
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
                Label {
                    id: t

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData.time
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsChip
                }
            }
        }
        Label {
            visible: root.hidden > 0
            text: "and " + root.hidden + " more"
            color: Tokens.dim
            font.pixelSize: Tokens.fsChip
        }
    }

    TapHandler {
        id: tap

        onTapped: root.clicked()
    }
}

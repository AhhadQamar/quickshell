// The middle of the stage: the mode's name with what it will capture, and under it where it goes
// (Copy, Save) and Capture.
import QtQuick
import qs.core
import qs.components

Item {
    required property var shot
    required property Item stage

        // ---- The middle: the mode, and what it will capture ---------------
        Item {
            id: readout

            x: stage.cx - width / 2
            y: shot.readoutTop
            width: Math.min(480, stage.width - 48)
            height: 52
            opacity: (0.25 + 0.75 * shot.swap) * shot.phase(0.25, 0.8)
            transform: Translate {
                y: (1 - shot.phase(0.25, 0.8)) * 12 + (1 - shot.swap) * 6
            }

            // The mode, with a soft shadow in the background colour so it reads on any picture
            Item {
                id: nameBox

                anchors.horizontalCenter: parent.horizontalCenter
                width: nameText.implicitWidth
                height: nameText.implicitHeight

                Label {
                    x: 0
                    y: 1.5
                    text: nameText.text
                    color: Qt.alpha(Matugen.background, 0.9)
                    font: nameText.font
                }

                Label {
                    id: nameText

                    text: shot.current.label
                    color: Matugen.foreground
                    font.pixelSize: Tokens.fsHero
                    font.bold: true
                    font.letterSpacing: -0.2
                }
            }

            // The same keys, as buttons: they turn the dial
            KeyCap {
                anchors.verticalCenter: nameBox.verticalCenter
                anchors.right: nameBox.left
                anchors.rightMargin: 18
                label: "\u2190"

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shot.turn(-1)
                }
            }

            KeyCap {
                anchors.verticalCenter: nameBox.verticalCenter
                anchors.left: nameBox.right
                anchors.leftMargin: 18
                label: "\u2192"

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shot.turn(1)
                }
            }

            // What it will capture: the size, the window, the monitor
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: nameBox.bottom
                anchors.topMargin: 8
                width: Math.min(implicitWidth, parent.width)
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                text: shot.detail
                color: shot.hasTarget ? Matugen.foreground : Matugen.muted
                style: Text.Outline
                styleColor: Qt.alpha(Matugen.background, 0.85)
                font.pixelSize: Tokens.fsMeta
            }
        }

        // ---- Where it goes, and Capture ---------------------------------
        Row {
            id: buttons

            x: stage.cx - width / 2
            y: stage.height - shot.foot - Tokens.buttonH
            spacing: Tokens.spaceMd
            opacity: shot.phase(0.35, 0.9)

            TextButton {
                glyph: Icons.copy
                text: "Copy"
                primary: shot.toClipboard
                onClicked: shot.toggleCopy()
            }

            TextButton {
                glyph: Icons.folder
                text: "Save"
                primary: shot.toFile
                onClicked: shot.toggleSave()
            }

            // A hairline between where it goes and the thing that does it
            Item {
                width: 1
                height: Tokens.buttonH

                Rectangle {
                    anchors.centerIn: parent
                    width: 1
                    height: 18
                    color: Tokens.outline
                }
            }

            ShotGo {
                enabled: shot.hasTarget && !shot.capturing
                breath: shot.breath
                glyph: Icons.check
                text: "Capture"
                onClicked: shot.capture()
            }
        }
}

// The stages of a build along the shell's ruler: done ones carry a check, the running one a
// ring that breathes, and the ticks between light up as they are passed. Under them, the
// line being worked on.
//   steps: [{ name, detail }]   current: the running step's index
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property var steps: []
    property int current: 0
    property string line: ""

    spacing: Tokens.spaceMd

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceSm

        Repeater {
            model: root.steps.length

            RowLayout {
                id: step

                required property int index
                readonly property bool done: index < root.current
                readonly property bool running: index === root.current
                readonly property var info: root.steps[index] ?? ({})

                Layout.fillWidth: index > 0
                spacing: Tokens.spaceSm

                // The ticks leading up to this step
                Item {
                    id: lead

                    Layout.fillWidth: true
                    Layout.minimumWidth: 12
                    Layout.preferredHeight: 22
                    visible: step.index > 0
                    clip: true

                    Repeater {
                        model: Math.max(0, Math.floor(lead.width / 6))

                        Rectangle {
                            required property int index

                            x: index * 6 + 1
                            anchors.verticalCenter: parent.verticalCenter
                            width: 1.5
                            height: index % 4 === 0 ? 9 : 6
                            radius: 1
                            color: step.done || step.running ? Qt.alpha(Tokens.accent, 0.75) : Tokens.rulerOff
                        }
                    }
                }
                Rectangle {
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    radius: width / 2
                    color: step.done ? Tokens.accentFill : "transparent"
                    border.width: 1.5
                    border.color: step.done || step.running ? Tokens.accent : Tokens.outline

                    CheckGlyph {
                        anchors.centerIn: parent
                        width: 12
                        height: 12
                        visible: step.done
                        color: Tokens.accent
                    }
                    Rectangle {
                        id: dot

                        anchors.centerIn: parent
                        visible: step.running
                        width: 8
                        height: 8
                        radius: 4
                        color: Tokens.accent

                        SequentialAnimation on opacity {
                            running: step.running && root.visible && !Tokens.reduceMotion
                            loops: Animation.Infinite
                            onStopped: dot.opacity = 1

                            NumberAnimation {
                                to: 0.3
                                duration: Tokens.ms(700)
                            }
                            NumberAnimation {
                                to: 1
                                duration: Tokens.ms(700)
                            }
                        }
                    }
                }
                ColumnLayout {
                    spacing: 0

                    Label {
                        text: step.info.name ?? ""
                        color: step.done || step.running ? Tokens.text : Tokens.dim
                        font.pixelSize: Tokens.fsMeta
                        font.weight: step.running ? Font.DemiBold : Font.Normal
                    }
                    Caption {
                        visible: text !== ""
                        text: step.info.detail ?? ""
                    }
                }
            }
        }
    }
    Label {
        Layout.fillWidth: true
        visible: root.line !== ""
        text: root.line
        elide: Text.ElideMiddle
        color: Tokens.dim
        font.pixelSize: Tokens.fsChip
    }
}

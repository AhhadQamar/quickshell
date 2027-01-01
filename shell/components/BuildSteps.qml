// The stages of a build along the shell's ruler: done ones carry a check that pops in, the
// running one a soft halo, and a light flows along the ticks leading into it. Under them,
// the line being worked on, in a quiet strip.
//   steps: [{ name, detail }]   current: the running step's index
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property var steps: []
    property int current: 0
    property string line: ""

    spacing: Tokens.spaceLg

    // 0..1 round and round while the build view shows: where the light is on its way
    property real flow: 0

    NumberAnimation on flow {
        running: root.visible && !Tokens.reduceMotion
        from: 0
        to: 1
        duration: Tokens.ms(1400)
        loops: Animation.Infinite
    }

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
                            id: tick

                            required property int index
                            // How close the light is, 0..1: only into the running step
                            readonly property real glow: step.running && !Tokens.reduceMotion ? Math.max(0, 1 - Math.abs((index * 6) / Math.max(1, lead.width) - root.flow * 1.4 + 0.2) * 6) : 0

                            x: index * 6 + 1
                            anchors.verticalCenter: parent.verticalCenter
                            width: 1.5
                            height: (index % 4 === 0 ? 9 : 6) + 5 * tick.glow
                            radius: 1
                            color: step.done ? Qt.alpha(Tokens.accent, 0.7) : (step.running ? Qt.alpha(Tokens.accent, 0.3 + 0.65 * tick.glow) : Tokens.rulerOff)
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

                    // The halo, breathing with the dot
                    Rectangle {
                        anchors.centerIn: parent
                        visible: step.running
                        width: parent.width + 4 + 6 * dot.opacity
                        height: width
                        radius: width / 2
                        color: Qt.alpha(Tokens.accent, 0.12 * dot.opacity)
                        z: -1
                    }
                    CheckGlyph {
                        anchors.centerIn: parent
                        width: 12
                        height: 12
                        visible: scale > 0
                        scale: step.done ? 1 : 0
                        color: Tokens.accent

                        Behavior on scale {
                            NumberAnimation {
                                duration: Tokens.popMs
                                easing.type: Tokens.easePop
                            }
                        }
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
    // What is being worked on right now
    Rectangle {
        Layout.fillWidth: true
        visible: root.line !== ""
        implicitHeight: 26
        radius: Tokens.rowR
        color: Tokens.fill

        Rectangle {
            id: lamp

            x: Tokens.spaceMd
            anchors.verticalCenter: parent.verticalCenter
            width: 5
            height: 5
            radius: 2.5
            color: Tokens.accent
            opacity: 0.4 + 0.6 * Math.abs(1 - 2 * root.flow)
        }
        Label {
            anchors.left: lamp.right
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Tokens.spaceMd
            anchors.rightMargin: Tokens.spaceMd
            text: root.line
            elide: Text.ElideMiddle
            color: Tokens.dim
            font.pixelSize: Tokens.fsChip
        }
    }
}

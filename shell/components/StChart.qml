// The chart of the screen time panel: one bar per hour (a day) or per day, tall for a busy one.
// A line marks the goal when it is in range; the accent's underline stands under the bar the
// words are about (the one under the pointer, else the busiest) and glides between bars. The
// bars rise in whenever `dataKey` changes (a new period), not on every refresh.
import QtQuick
import qs.core

Item {
    id: root

    property var values: []
    property real maxValue: 1
    // Where the goal line goes, in the same units as values (-1 for none)
    property real goal: -1
    // Labels under the bars ("" for none), the bar that is now (-1 for none), the marked bar
    property var axis: []
    property int nowIndex: -1
    property int mark: -1
    property string dataKey: ""
    // The words for the hovered bar ("14:00 to 15:00 · 42m")
    property string tipText: ""
    readonly property int hoverIndex: hover.hovered && stepW > 0 ? Math.max(0, Math.min(values.length - 1, Math.floor(hover.point.position.x / stepW))) : -1
    readonly property real stepW: values.length > 0 ? width / values.length : 0
    readonly property real barsH: height - 18
    property real rise: 1
    property real markX: mark >= 0 ? mark : 0

    signal hovered(int index)

    implicitHeight: 112

    onHoverIndexChanged: hovered(hoverIndex)
    onDataKeyChanged: riseAnim.restart()

    Behavior on markX {
        NumberAnimation {
            duration: Tokens.baseMs
            easing.type: Tokens.easeMove
        }
    }

    NumberAnimation {
        id: riseAnim

        target: root
        property: "rise"
        from: 0
        to: 1
        duration: Tokens.enterMs
        easing.type: Tokens.easeMove
    }

    HoverHandler {
        id: hover
    }

    // The column under the pointer
    Rectangle {
        visible: root.hoverIndex >= 0
        x: root.hoverIndex * root.stepW
        width: root.stepW
        height: root.barsH
        radius: Math.min(6, root.stepW / 2)
        color: Tokens.hoverFill
    }

    // The floor the bars stand on
    Rectangle {
        y: root.barsH + 1
        width: parent.width
        height: 1
        color: Tokens.outline
    }

    Repeater {
        model: root.values.length

        delegate: Item {
            id: slot

            required property int index
            readonly property real v: root.values[index] ?? 0
            readonly property bool marked: index === root.mark
            readonly property bool over: root.goal > 0 && v > root.goal
            // Each bar rises a moment after the one before it
            readonly property real grow: Math.max(0, Math.min(1, root.rise * 1.7 - index * 0.7 / Math.max(1, root.values.length)))

            x: index * root.stepW
            width: root.stepW
            height: root.barsH

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: Math.max(2, slot.width * 0.62)
                height: slot.v > 0 ? Math.max(4, Math.min(1, slot.v / root.maxValue) * (root.barsH - 4) * slot.grow) : 2
                radius: Math.min(width / 2, 3)
                antialiasing: true
                opacity: slot.v > 0 ? 1 : 0.6
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: slot.over ? Tokens.critical : Tokens.accent
                    }
                    GradientStop {
                        position: 1
                        color: Qt.alpha(slot.over ? Tokens.critical : Tokens.accent, slot.marked || slot.index === root.nowIndex ? 0.7 : 0.32)
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }
        }
    }

    // The goal
    Rectangle {
        visible: root.goal > 0
        width: parent.width
        height: 1
        y: root.barsH * (1 - Math.min(1, root.goal / root.maxValue))
        color: Qt.alpha(Tokens.critical, 0.55)
    }

    // The accent's underline, under the marked bar
    Rectangle {
        visible: root.mark >= 0
        x: root.markX * root.stepW + (root.stepW - width) / 2
        y: root.barsH + 3
        width: Math.max(6, root.stepW * 0.62)
        height: 2
        radius: 1
        color: Tokens.accent
    }

    // What the hovered bar says, above it
    Rectangle {
        id: tip

        readonly property real barTop: root.hoverIndex >= 0 ? root.barsH - Math.max(4, Math.min(1, (root.values[root.hoverIndex] ?? 0) / root.maxValue) * (root.barsH - 4)) : 0

        visible: opacity > 0.01
        opacity: root.hoverIndex >= 0 && root.tipText !== "" ? 1 : 0
        x: Math.max(0, Math.min(root.width - width, (root.hoverIndex + 0.5) * root.stepW - width / 2))
        y: Math.max(-height - 2, barTop - height - 6)
        width: tipLabel.implicitWidth + 2 * Tokens.spaceMd
        height: tipLabel.implicitHeight + Tokens.spaceSm
        radius: height / 2
        color: Tokens.surface
        border.width: 1
        border.color: Tokens.outlineHi

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }

        Label {
            id: tipLabel

            anchors.centerIn: parent
            text: root.tipText
            font.pixelSize: Tokens.fsChip
        }
    }

    Repeater {
        model: root.axis.length

        delegate: Label {
            required property int index

            x: index * root.stepW + (root.stepW - implicitWidth) / 2
            y: root.height - implicitHeight
            text: root.axis[index]
            color: Tokens.dim
            font.pixelSize: Tokens.fsCaption
        }
    }
}

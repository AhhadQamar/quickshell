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
    readonly property int hoverIndex: hover.hovered && stepW > 0 ? Math.max(0, Math.min(values.length - 1, Math.floor(hover.point.position.x / stepW))) : -1
    readonly property real stepW: values.length > 0 ? width / values.length : 0
    readonly property real barsH: height - 18
    property real rise: 1
    property real markX: mark >= 0 ? mark : 0

    signal hovered(int index)

    implicitHeight: 96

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

    Repeater {
        model: root.values.length

        delegate: Item {
            id: slot

            required property int index
            readonly property real v: root.values[index] ?? 0
            readonly property bool marked: index === root.mark
            readonly property bool over: root.goal > 0 && v > root.goal

            x: index * root.stepW
            width: root.stepW
            height: root.barsH

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: Math.max(2, slot.width * 0.62)
                height: slot.v > 0 ? Math.max(3, Math.min(1, slot.v / root.maxValue) * root.barsH * root.rise) : 2
                radius: Math.min(width / 2, 3)
                antialiasing: true
                color: slot.over ? Tokens.critical : (slot.marked || slot.index === root.nowIndex ? Tokens.accent : (slot.v > 0 ? Qt.alpha(Tokens.accent, 0.45) : Tokens.trackLine))

                Behavior on color {
                    ColorAnimation {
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

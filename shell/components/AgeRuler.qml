// How far behind each pending update is, on the shell's ruler: today at the left end, the
// oldest at the right (the scale rounds up to a week, two weeks, a month...). Every update
// stands as a marker where its age puts it; the one picked in the list is taller, in the
// accent, and carries its name and age above it. The ticks up to it are lit, like progress, and
// a click on a marker picks it.
// The picked marker has a round head and a soft glow, the label says how many others share
// its day, and the ruler sweeps in from today when it appears.
//   marks: [{ days, name }]   selected: the index of the picked mark, or -1
import QtQuick
import qs.core

Item {
    id: root

    property var marks: []
    property int selected: -1
    readonly property var scales: [7, 14, 30, 60, 90, 180, 365]
    readonly property real oldest: marks.reduce((m, x) => Math.max(m, x.days), 0)
    readonly property int span: scales.find(s => s >= oldest) ?? 365

    readonly property bool has: selected >= 0 && selected < marks.length

    // Others on the same day sit under the same marker
    readonly property int sharing: has ? marks.filter(m => m.days === marks[selected].days).length - 1 : 0
    // 0..1: how far out from today the sweep has reached
    property real drawn: 0

    signal picked(int index)

    Component.onCompleted: drawn = 1

    Behavior on drawn {
        NumberAnimation {
            duration: Tokens.enterMs
            easing.type: Tokens.easeMove
        }
    }

    function xOf(days: real): real {
        return Math.max(2, Math.min(width - 2, width * days / span));
    }

    implicitHeight: 74

    // The name of the picked update, above its marker and kept inside the ruler
    Label {
        visible: root.has
        text: visible ? root.marks[root.selected].name + (root.marks[root.selected].days > 0 ? "  ·  " + root.marks[root.selected].days + " d" : "  ·  today") + (root.sharing > 0 ? "  ·  +" + root.sharing + " that day" : "") : ""
        x: Math.max(0, Math.min(root.width - width, root.xOf(visible ? root.marks[root.selected].days : 0) - width / 2))
        y: 0
        color: Tokens.accent
        font.pixelSize: Tokens.fsMeta
        font.weight: Font.DemiBold

        Behavior on x {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }
    }

    BarRuler {
        id: ruler

        y: 24
        width: parent.width
        flat: true
        inset: 0
        tall: 2
        markOpacity: 0
        fillStrength: 0.9
        // Lit up to the picked update
        fillX: root.has ? root.xOf(root.marks[root.selected].days) * root.drawn : -1

        Behavior on fillX {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }
    }

    // A soft glow behind the picked marker
    Repeater {
        model: 3

        Rectangle {
            required property int index

            visible: root.has
            x: (root.has ? root.xOf(root.marks[root.selected].days) : 0) - width / 2
            y: ruler.y + (ruler.height - height) / 2
            width: 8 + index * 6
            height: 32 + index * 4
            radius: width / 2
            color: Qt.alpha(Tokens.accent, 0.09 - index * 0.028)

            Behavior on x {
                NumberAnimation {
                    duration: Tokens.moveMs
                    easing.type: Tokens.easeMove
                }
            }
        }
    }

    Repeater {
        model: root.marks

        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property bool picked: index === root.selected

            x: root.xOf(modelData.days) - width / 2
            width: 2
            height: picked ? 34 : 22
            y: ruler.y + (ruler.height - height) / 2
            radius: 1
            color: picked ? Tokens.accent : Qt.alpha(Tokens.accent, 0.5)
            z: picked ? 1 : 0
            opacity: modelData.days / root.span <= root.drawn ? 1 : 0

            // The picked marker's head
            Rectangle {
                visible: parent.picked
                anchors.horizontalCenter: parent.horizontalCenter
                y: -3
                width: 6
                height: 6
                radius: 3
                color: Tokens.accent
            }

            // A click on the marker picks its update; the touch area is wider than the line
            MouseArea {
                x: -6
                width: 14
                height: parent.height
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(parent.index)
            }

            Behavior on x {
                NumberAnimation {
                    duration: Tokens.moveMs
                    easing.type: Tokens.easeMove
                }
            }
            Behavior on height {
                NumberAnimation {
                    duration: Tokens.moveMs
                    easing.type: Tokens.easeMove
                }
            }
        }
    }

    Caption {
        y: 58
        text: "today"
    }
    Caption {
        y: 58
        x: (root.width - width) / 2
        text: Math.round(root.span / 2) + " days"
    }
    Caption {
        y: 58
        x: root.width - width
        text: root.span + " days"
    }
}

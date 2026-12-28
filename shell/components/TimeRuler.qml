// The shell's ruler as a timeline: the right end is now, the left is as far back as the
// oldest mark (at least an hour, at most a day). A tick with something in it stands taller,
// the more the taller; the needle marks the chosen one and carries its app and age. The ticks
// sweep in from now backwards when it appears. Hover reads, click picks.
//   marks: [{ key, name, time (epoch milliseconds), tone (a colour) }]
import QtQuick
import qs.core

Item {
    id: root

    property var marks: []
    property string selected: ""
    // Epoch milliseconds
    property real now: 0

    signal picked(string key)

    readonly property int count: Math.max(1, Math.floor(width / 6))
    readonly property real span: Math.max(3600000, Math.min(86400000, marks.reduce((a, m) => Math.max(a, now - m.time), 0)))
    // What falls in each tick
    readonly property var buckets: {
        const out = Array.from({
            "length": count
        }, () => []);
        for (const m of marks)
            out[tickOf(m.time)].push(m);
        return out;
    }
    readonly property var chosen: marks.find(m => m.key === selected) ?? null
    readonly property int chosenTick: chosen ? tickOf(chosen.time) : -1
    readonly property int hoveredTick: hover.hovered ? Math.max(0, Math.min(count - 1, Math.floor(hover.point.position.x / 6))) : -1

    // Older than the span stays at the left end
    function tickOf(time: real): int {
        return Math.max(0, Math.min(count - 1, Math.round((1 - (now - time) / span) * (count - 1))));
    }

    function words(ms: real): string {
        const m = Math.round(ms / 60000);
        if (m < 1)
            return "now";
        return m < 60 ? m + " min ago" : Math.round(m / 60) + " h ago";
    }

    // The closest filled tick to the one clicked, if it is near enough
    function pickAt(tick: int): void {
        for (let d = 0; d <= 3; d++) {
            const found = buckets[tick - d]?.[0] ?? buckets[tick + d]?.[0];
            if (found) {
                picked(found.key);
                return;
            }
        }
    }

    // 0..1: how far back the sweep has reached
    property real drawn: 0

    implicitHeight: 54

    Component.onCompleted: drawn = 1

    Behavior on drawn {
        NumberAnimation {
            duration: Tokens.enterMs
            easing.type: Tokens.easeMove
        }
    }

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            readonly property var here: root.buckets[index] ?? []
            // Ticks near the needle and the pointer rise, as on the shell's other rulers
            readonly property real near: Math.max(root.chosenTick < 0 ? 0 : 1 - Math.abs(index - root.chosenTick) / 4, root.hoveredTick < 0 ? 0 : 1 - Math.abs(index - root.hoveredTick) / 4, 0)

            x: index * 6 + 1
            y: 38 - height
            opacity: index >= (1 - root.drawn) * (root.count - 1) ? 1 : 0
            width: here.length > 0 ? 3 : 1.5
            height: (here.length > 0 ? 11 + Math.min(here.length, 4) * 2 : 6) + 4 * near
            radius: width / 2
            color: here.length > 0 ? here[0].tone : Tokens.rulerOff

            Behavior on height {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }
        }
    }
    // A soft glow behind the needle
    Repeater {
        model: 3

        Rectangle {
            required property int index

            visible: root.chosenTick >= 0
            x: root.chosenTick * 6 + 2.5 - width / 2
            y: 28 - height / 2
            width: 8 + index * 6
            height: 24 + index * 4
            radius: width / 2
            color: Qt.alpha(Tokens.accent, 0.08 - index * 0.025)
        }
    }
    Rectangle {
        visible: root.chosenTick >= 0
        x: root.chosenTick * 6 + 2.5 - width / 2
        y: 14
        width: 6
        height: 6
        radius: 3
        color: Tokens.text
    }
    // Which one the needle is on, kept inside the ruler's ends
    Label {
        visible: root.chosen !== null
        x: Math.max(0, Math.min(root.width - width, root.chosenTick * 6 + 2.5 - width / 2))
        width: Math.min(implicitWidth, root.width)
        elide: Text.ElideRight
        text: root.chosen ? root.chosen.name + "  ·  " + root.words(root.now - root.chosen.time) : ""
        font.pixelSize: Tokens.fsMeta
        font.weight: Font.DemiBold
    }
    Rectangle {
        visible: root.chosenTick >= 0
        x: root.chosenTick * 6 + 1.5
        y: 16
        width: 2
        height: 24
        radius: 1
        color: Tokens.text

        Behavior on x {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }
    }

    Caption {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        text: root.words(root.span)
    }
    Caption {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        visible: root.hoveredTick >= 0
        color: Tokens.text
        text: root.words(root.span * (1 - root.hoveredTick / Math.max(1, root.count - 1)))
    }
    Caption {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        text: "Now"
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        onTapped: point => root.pickAt(Math.floor(point.position.x / 6))
    }
}

// The shell's ruler as a live meter: what `node` is playing or hearing, newest at the right,
// running off to the left and fading, with a needle riding the live end. Ticks that hit full
// scale turn red. It jumps up with a sound and falls back gently, and listens only while it
// can be seen.
import QtQuick
import qs.core

Item {
    id: root

    property var node: null
    property bool muted: false

    readonly property int count: Math.max(1, Math.floor(width / 6))
    readonly property bool available: source.status === Loader.Ready
    // One reading a tick, the newest last
    property var levels: []
    readonly property real live: levels.length > 0 ? levels[levels.length - 1] : 0

    visible: available
    implicitHeight: available ? 30 : 0

    Loader {
        id: source

        source: Qt.resolvedUrl("PeakSource.qml")
    }
    Binding {
        target: source.item
        when: source.item !== null
        property: "node"
        value: root.node
    }
    Binding {
        target: source.item
        when: source.item !== null
        property: "enabled"
        value: root.visible && root.node !== null
    }

    Timer {
        interval: 40
        running: root.visible && root.available && !Tokens.reduceMotion
        repeat: true
        onTriggered: {
            const peak = root.muted ? 0 : Math.min(1, source.item?.peak ?? 0);
            // Up at once, down by degrees
            const fallen = root.live * 0.78;
            const next = root.muted ? 0 : Math.max(peak, fallen < 0.01 ? 0 : fallen);
            // In silence there is nothing to move
            if (next === 0 && root.levels.every(v => v === 0))
                return;
            root.levels = root.levels.concat(next).slice(-root.count);
        }
    }

    Repeater {
        model: root.count - 2

        Rectangle {
            required property int index
            // Quiet sounds are lifted so they still show
            readonly property real raw: root.levels[root.levels.length - (root.count - 2) + index] ?? 0
            readonly property real level: Math.pow(raw, 0.6)
            // 0 at the old end to 1 at the new
            readonly property real age: index / Math.max(1, root.count - 3)

            x: index * 6 + 1
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 3 + 25 * level
            radius: 1
            color: level > 0.02 ? Qt.alpha(raw > 0.98 ? Tokens.critical : Tokens.accent, 0.15 + 0.8 * age * age) : Tokens.rulerOff

            Behavior on height {
                NumberAnimation {
                    duration: Tokens.pressMs
                }
            }
        }
    }

    // The live end: a needle with a round head, glowing with the sound
    Item {
        x: (root.count - 1) * 6 + 1
        width: 2
        height: parent.height

        Rectangle {
            anchors.centerIn: parent
            width: 8 + 8 * Math.pow(root.live, 0.6)
            height: 18 + 12 * Math.pow(root.live, 0.6)
            radius: width / 2
            color: Qt.alpha(Tokens.accent, 0.14 * root.live)
        }
        Rectangle {
            anchors.centerIn: parent
            width: 2
            height: 14 + 16 * Math.pow(root.live, 0.6)
            radius: 1
            color: root.muted ? Tokens.dim : Tokens.text

            Behavior on height {
                NumberAnimation {
                    duration: Tokens.pressMs
                }
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: -2
                width: 5
                height: 5
                radius: 2.5
                color: parent.color
            }
        }
    }
}

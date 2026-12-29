// The shell's ruler as a live meter: what `node` is playing or hearing, newest at the right,
// running off to the left and fading. It listens only while it can be seen.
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
        interval: 50
        running: root.visible && root.available && !Tokens.reduceMotion
        repeat: true
        onTriggered: {
            const peak = root.muted ? 0 : Math.min(1, source.item?.peak ?? 0);
            // In silence there is nothing to move
            if (peak === 0 && root.levels.every(v => v === 0))
                return;
            root.levels = root.levels.concat(peak).slice(-root.count);
        }
    }

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            // Quiet sounds are lifted so they still show
            readonly property real level: Math.pow(root.levels[root.levels.length - root.count + index] ?? 0, 0.6)
            // 0 at the old end to 1 at the new
            readonly property real age: index / Math.max(1, root.count - 1)

            x: index * 6 + 1
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 3 + 25 * level
            radius: 1
            color: level > 0.02 ? Qt.alpha(Tokens.accent, 0.25 + 0.7 * age) : Tokens.rulerOff

            Behavior on height {
                NumberAnimation {
                    duration: Tokens.pressMs
                }
            }
        }
    }
}

// The on-screen display while a panel is open: a short meter in the middle of the bar,
// where the workspaces are, so it covers nothing of the panel. A level is a meter and a
// number, a switch its name and a word. With no panel open, host/OsdDrop shows it.
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services

RowLayout {
    id: root

    // Where the meter is: it glides to each new value, and jumps when the kind changes
    property real shownValue: OsdState.value
    property bool snap: false
    readonly property color tone: OsdState.dimmed ? Tokens.dim : (OsdState.over ? Tokens.critical : Tokens.accent)

    width: 280
    spacing: Tokens.spaceLg

    Behavior on shownValue {
        enabled: !root.snap

        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    Connections {
        target: OsdState

        function onPresented(fresh) {
            if (!fresh)
                return;
            root.snap = true;
            root.shownValue = OsdState.value;
            root.snap = false;
            root.shownValue = Qt.binding(() => OsdState.value);
        }
    }

    Component {
        id: speaker

        VolumeGlyph {
            level: Audio.volume
            muted: OsdState.dimmed
        }
    }

    Component {
        id: sun

        BrightnessGlyph {
            level: root.shownValue
        }
    }

    Component {
        id: bell

        BellGlyph {
            dnd: !OsdState.dimmed
        }
    }

    Chip {
        size: 24
        active: !OsdState.dimmed
        underline: false
        tint: root.tone
        glyph: OsdState.kind === "volume" ? speaker : (OsdState.kind === "brightness" ? sun : (OsdState.kind === "dnd" ? bell : null))
        icon: OsdState.kind === "mic" ? (OsdState.dimmed ? Icons.micOff : Icons.mic) : ""
        text: OsdState.letter
    }

    BarRuler {
        Layout.fillWidth: true
        visible: OsdState.isLevel
        flat: true
        inset: 1
        glide: false
        tall: 1.6
        fillStrength: 1
        tint: root.tone
        fillX: root.shownValue > 0 ? Math.min(1, root.shownValue) * width : -1
        markX: Math.max(1, Math.min(1, root.shownValue) * width)
    }

    Caption {
        Layout.fillWidth: true
        visible: !OsdState.isLevel
        text: OsdState.title
    }

    Label {
        Layout.preferredWidth: 40
        horizontalAlignment: Text.AlignRight
        text: OsdState.reading
        color: OsdState.dimmed ? Tokens.dim : (OsdState.over ? Tokens.critical : Tokens.text)
        font.weight: Font.DemiBold
    }
}

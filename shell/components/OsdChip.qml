// The picture of what the on-screen display is changing, in a chip: the same one in the
// bar (bar/BarOsd) and in the drop-down (components/OsdPill). Plain values only.
// The lock keys have no picture and show `letter` instead.
import QtQuick
import qs.core

Chip {
    id: root

    // "volume", "brightness", "mic", "caps", "num" or "dnd"
    property string kind: "volume"
    property real level: 0
    property bool off: false
    property string letter: ""

    size: 24
    active: !off
    underline: false
    glyph: kind === "volume" ? speaker : (kind === "brightness" ? sun : (kind === "dnd" ? bell : null))
    icon: kind === "mic" ? (off ? Icons.micOff : Icons.mic) : ""
    text: letter

    Component {
        id: speaker

        VolumeGlyph {
            level: root.level
            muted: root.off
        }
    }

    Component {
        id: sun

        BrightnessGlyph {
            level: root.level
        }
    }

    Component {
        id: bell

        BellGlyph {
            dnd: !root.off
        }
    }
}

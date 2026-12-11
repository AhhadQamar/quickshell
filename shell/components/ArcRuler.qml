// The curved ruler of a panel: a countdown in miniature (the clock tab's). The accent
// marker stands at `mark` (0..1), the ticks behind it are lit and the ones beside it rise
// like a magnifier. It arrives as the calendar does: the ticks unfurl from a tight dome
// into the calm arc, washed in the wallpaper's palette, and the colour drains as they land.
// (BarRuler is the short one for the bar; this one is for the inside of a panel.)
import QtQuick
import qs.core

Item {
    id: root

    // Where the marker stands, 0..1 along the ruler; below 0 there is no marker
    property real mark: 0
    property color tint: Tokens.accent
    // false makes the marker snap (the stopwatch wraps round every minute and must not glide back)
    property bool glide: true
    // One tick per step. `lit` tints the ticks behind the marker (progress); `weekly` makes the
    // long ticks every seventh (a month) instead of every fifth.
    property int count: 41
    property bool lit: true
    property bool weekly: false

    readonly property real inset: 10
    readonly property real step: count > 1 ? (width - inset * 2) / (count - 1) : 0

    // The radius the ruler rests at and the dome it arrives as
    readonly property real arcR: 520
    readonly property real domeR: 280
    // 1 = just created (tight dome, spectrum on), 0 = calm. Plain `property real` for the Behaviors.
    property real fan: 1
    property real intro: 0
    readonly property real arcNow: 1 / (1 / arcR + (1 / domeR - 1 / arcR) * fan)

    // Where the marker is along the ruler, in pixels
    property real markX: mark >= 0 ? xOf(clamp(mark, 0, 1) * (count - 1)) : width / 2

    function clamp(v: real, a: real, b: real): real {
        return Math.max(a, Math.min(b, v));
    }

    function xOf(i: real): real {
        return inset + i * step;
    }

    // How far a point at x sits below the top of the arc
    function dropAt(x: real): real {
        const r = arcNow;
        return r - Math.sqrt(Math.max(0, r * r - (x - width / 2) * (x - width / 2)));
    }

    // `base` washed with one of the palette's colours, chosen by position f
    // across the ruler. The wash is `fan` strong, so it only shows while arriving.
    function spectral(base: color, f: real, a: real): color {
        const ramp = [Matugen.color1, Matugen.color2, Matugen.color3, Matugen.color4, Matugen.color5, Matugen.color6];
        const t = clamp(f, 0, 1) * (ramp.length - 1);
        const i = Math.min(ramp.length - 2, Math.floor(t));
        const c = Qt.tint(ramp[i], Qt.alpha(ramp[i + 1], t - i));
        return Qt.alpha(Qt.tint(base, Qt.alpha(c, 0.9 * fan)), a);
    }

    implicitHeight: 30
    Component.onCompleted: {
        fan = 0;
        intro = 1;
    }

    Behavior on fan {
        NumberAnimation {
            duration: Tokens.sweepMs + Tokens.fadeMs
            easing.type: Tokens.easeMove
        }
    }
    Behavior on intro {
        NumberAnimation {
            duration: Tokens.enterMs + Tokens.baseMs
            easing.type: Tokens.easeMove
        }
    }
    Behavior on markX {
        enabled: root.glide && root.mark >= 0

        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeEnter
        }
    }

    Repeater {
        model: root.count

        delegate: Rectangle {
            id: tick

            required property int index

            readonly property real tx: root.xOf(index)
            readonly property real a: (tx - root.width / 2) / root.arcNow
            readonly property bool major: root.weekly ? ((index + 1) % 7 === 0 || index === 0) : index % 5 === 0
            readonly property real near: root.mark >= 0 ? Math.max(0, 1 - Math.abs(tx - root.markX) / 34) : 0
            // Behind the marker: time already gone by
            readonly property bool gone: root.lit && root.mark >= 0 && tx <= root.markX
            // Swing in from the middle outwards
            readonly property real arrive: root.clamp(root.intro * 2 - 0.3 - Math.abs(tx - root.width / 2) / Math.max(1, root.width) * 0.6, 0, 1)

            x: tx - 0.75
            y: 4 + root.dropAt(tx)
            width: 1.5
            height: (major ? 8 : 5) + 6 * near
            radius: 0.75
            antialiasing: true
            transformOrigin: Item.Top
            rotation: a * 180 / Math.PI
            opacity: arrive
            color: Qt.tint(root.spectral(Tokens.text, tx / Math.max(1, root.width), major ? 0.5 : 0.3), Qt.alpha(root.tint, Math.max(0.8 * near, gone ? 0.5 : 0)))
        }
    }

    // The marker
    Rectangle {
        visible: root.mark >= 0
        readonly property real a: (root.markX - root.width / 2) / root.arcNow

        x: root.markX - 1
        y: 2 + root.dropAt(root.markX)
        width: 2
        height: 16
        radius: 1
        antialiasing: true
        color: root.tint
        transformOrigin: Item.Top
        rotation: a * 180 / Math.PI
        opacity: root.clamp(root.intro * 2 - 0.5, 0, 1)
    }
}

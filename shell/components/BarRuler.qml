// A short hairline ruler for the bar: the dial's ruler in miniature. It sits
// above a row of glass (the clock's capsule, the status discs).
//
// Ticks are a fixed distance apart, so a wider piece of glass just gets more
// of them. A 2px accent marker stands where `markX` says, and the ticks beside
// it rise like a magnifier. The curve is gentle on purpose: the bar is only
// 44px tall, so the ruler may sag a pixel or two and no more.
//
// When the bar appears the ticks swing in from the middle, washed in the
// wallpaper palette (Matugen.color1..6), and the colour drains as they land.

import QtQuick
import qs.core

Item {
    id: root

    // Where the marker stands (this item's pixels) and how visible it is.
    // `glide` off makes the marker snap instead of sliding to a new markX.
    property real markX: 0
    property real markOpacity: 1
    property bool glide: true
    // Ticks left of this x (this item's pixels) take a soft accent, so the
    // ruler can show progress; -1 (the default) tints none
    property real fillX: -1
    // The colour of the lit ticks and the marker, how strongly the lit ticks take
    // it, and how tall everything stands (1 = the bar's own)
    property color tint: Tokens.accent
    property real fillStrength: 0.55
    property real tall: 1

    // Pixels between ticks, how often a tick is a long one, and the room left
    // clear at each end (so ticks stay off the glass's rounded ends)
    property real step: 6
    property int majorEvery: 4
    property real inset: Tokens.spaceLg

    // 0 = just created, 1 = calm. Plain `property real` because it has a Behavior.
    property real intro: 0

    // Radius of the arc the ticks sit on: big, so the curve is slight. `flat` lays them
    // on a straight line instead (a wide ruler would sag too far on the arc).
    property bool flat: false
    readonly property real arcR: 5000
    readonly property int count: Math.max(0, Math.floor((width - inset * 2) / step) + 1)

    function clamp(v, a, b) {
        return Math.max(a, Math.min(b, v));
    }

    function xOf(i) {
        return inset + i * step;
    }

    // How far a point at x sits below the top of the arc
    function dropAt(x) {
        if (flat)
            return 0;
        return arcR - Math.sqrt(Math.max(0, arcR * arcR - (x - width / 2) * (x - width / 2)));
    }

    // `base` washed with one of the palette's colours, chosen by position f
    // across the ruler. The wash fades out as `intro` reaches 1.
    function spectral(base, f, a) {
        const ramp = [Matugen.color1, Matugen.color2, Matugen.color3, Matugen.color4, Matugen.color5, Matugen.color6];
        const t = clamp(f, 0, 1) * (ramp.length - 1);
        const i = Math.min(ramp.length - 2, Math.floor(t));
        const c = Qt.tint(ramp[i], Qt.alpha(ramp[i + 1], t - i));
        return Qt.alpha(Qt.tint(base, Qt.alpha(c, 0.9 * (1 - intro))), a);
    }

    implicitHeight: 10 * tall
    Component.onCompleted: intro = 1

    Behavior on intro {
        NumberAnimation {
            duration: Tokens.sweepMs
            easing.type: Tokens.easeEnter
        }
    }
    Behavior on markX {
        enabled: root.glide

        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeEnter
        }
    }
    Behavior on markOpacity {
        NumberAnimation {
            duration: Tokens.fadeMs
        }
    }

    Repeater {
        model: root.count

        delegate: Rectangle {
            id: tick

            required property int index

            readonly property real tx: root.xOf(index)
            readonly property real a: root.flat ? 0 : (tx - root.width / 2) / root.arcR
            readonly property bool major: index % root.majorEvery === 0
            // Ticks near the marker rise (and only while the marker shows)
            readonly property real near: Math.max(0, 1 - Math.abs(tx - root.markX) / 34) * root.markOpacity
            readonly property bool filled: root.fillX >= 0 && tx <= root.fillX
            // Swing in from the middle outwards
            readonly property real arrive: root.clamp(root.intro * 2 - 0.3 - Math.abs(tx - root.width / 2) / Math.max(1, root.width) * 0.6, 0, 1)

            x: tx - 0.75
            y: 1 + root.dropAt(tx)
            width: 1.5
            height: ((major ? 4 : 3) + 2.5 * near) * root.tall
            radius: 0.75
            antialiasing: true
            transformOrigin: Item.Top
            rotation: a * 180 / Math.PI
            opacity: arrive
            color: Qt.tint(root.spectral(Tokens.text, tx / Math.max(1, root.width), major ? 0.5 : 0.3), Qt.alpha(root.tint, Math.max(0.8 * near, filled ? root.fillStrength : 0)))
        }
    }

    // The accent marker
    Rectangle {
        readonly property real a: root.flat ? 0 : (root.markX - root.width / 2) / root.arcR

        x: root.markX - 1
        y: root.dropAt(root.markX)
        width: 2
        height: 7 * root.tall
        radius: 1
        antialiasing: true
        transformOrigin: Item.Top
        rotation: a * 180 / Math.PI
        color: root.tint
        opacity: root.markOpacity * root.clamp(root.intro * 2 - 0.5, 0, 1)
    }
}

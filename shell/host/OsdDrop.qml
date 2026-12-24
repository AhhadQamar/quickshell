// The on-screen display, as a small tab hanging from the bar: the host draws the outline (the
// same one a panel gets), this is what sits inside it and the entrance that grows it. It is
// only shown while nothing else is open on this screen. What it shows and when is
// services/OsdState. It takes no input: the host leaves its area out of the window's mask.
import QtQuick
import qs.core
import qs.components
import qs.services

Item {
    id: root

    // This is the screen that has focus, and no panel is open on it
    property bool active: false
    // 0 hidden .. 1 in place (a little over while it settles); the host sizes the tab by it
    property real reveal: 0
    readonly property real wantW: pill.implicitWidth + 2 * Tokens.spaceXl
    // Room above for the bar's edge and below for the tab's rounded corners, so nothing is clipped
    readonly property real wantH: pill.implicitHeight + Tokens.spaceLg + Tokens.tabR + 2
    readonly property bool want: active && OsdState.shown
    // Where the meter is: it glides to each new value, and jumps when the kind changes
    property real shownValue: 0
    property bool snap: false

    width: wantW
    height: wantH
    opacity: Math.max(0, Math.min(1, (reveal - 0.35) / 0.5))

    onWantChanged: run(want)
    onActiveChanged: if (!active) {
        anim.stop();
        reveal = 0;
    }

    // Opens (a small overshoot) or closes (quicker, none)
    function run(open: bool): void {
        anim.stop();
        anim.to = open ? 1 : 0;
        anim.duration = open ? Tokens.tabEnterMs : Tokens.tabExitMs;
        anim.easing.type = open ? Tokens.easePop : Tokens.easeMove;
        anim.start();
    }

    Behavior on shownValue {
        enabled: !root.snap

        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    NumberAnimation {
        id: anim

        target: root
        property: "reveal"
        easing.overshoot: Tokens.tabOvershoot
    }

    Connections {
        target: OsdState

        function onPresented(fresh) {
            if (fresh) {
                // A level jumps to its value. A switch starts at its other end and slides
                // across, so the change itself is what you see.
                root.snap = true;
                root.shownValue = OsdState.isLevel ? OsdState.value : 1 - OsdState.value;
                root.snap = false;
            }
            // Bound, not copied: this runs from the change's own signal, so `value` may
            // not have caught up yet
            root.shownValue = Qt.binding(() => OsdState.value);
            pill.pulse();
        }
    }

    OsdPill {
        id: pill

        x: Tokens.spaceXl
        y: Tokens.spaceLg
        kind: OsdState.kind
        letter: OsdState.letter
        title: OsdState.title
        detail: OsdState.detail
        reading: OsdState.reading
        value: root.shownValue
        dimmed: OsdState.dimmed
        over: OsdState.over
    }
}

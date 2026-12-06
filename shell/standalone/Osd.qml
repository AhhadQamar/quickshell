// The on-screen display: a small glass pill low in the middle of the screen that has
// focus, shown for a moment when the volume, brightness, microphone, Caps or Num Lock or
// do not disturb changes, then settling away. What it shows and when is services/OsdState;
// the pill itself is components/OsdPill. It never takes input: clicks go through it.
//
// It sits at the bottom, away from the bar's stages and the toasts, so none of them cover
// each other. To move it to the top, change `anchors` and `margins` below.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.components
import qs.services

Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
        id: win

        required property var modelData

        readonly property bool onThisScreen: SurfaceState.focusedScreen === "" ? modelData === Quickshell.screens[0] : SurfaceState.focusedScreen === modelData.name

        // 0 = hidden, 1 = in place (a little over while it settles)
        property real appear: 0
        // Where the meter is: it glides to each new value, and jumps when the kind changes
        property real shownValue: 0
        property bool snap: false

        screen: modelData
        // The window outlives `shown` until the slide away has finished
        visible: onThisScreen && (OsdState.shown || appear > 0.001)
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        implicitWidth: pill.implicitWidth + 2 * Tokens.spaceXl
        implicitHeight: pill.implicitHeight + 2 * Tokens.spaceXl

        anchors {
            bottom: true
        }
        margins {
            bottom: 40
        }

        // An empty region: every click goes to what is underneath
        mask: Region {}

        Behavior on shownValue {
            enabled: !win.snap

            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }

        // Opens (rising, with a small overshoot) or closes (quicker, no overshoot)
        function run(open: bool): void {
            anim.stop();
            anim.to = open ? 1 : 0;
            anim.duration = open ? Tokens.tabEnterMs : Tokens.tabExitMs;
            anim.easing.type = open ? Tokens.easePop : Tokens.easeMove;
            anim.start();
        }

        NumberAnimation {
            id: anim

            target: win
            property: "appear"
            easing.overshoot: Tokens.tabOvershoot
        }

        Connections {
            target: OsdState

            function onShownChanged() {
                win.run(OsdState.shown);
            }

            function onPresented(fresh) {
                if (fresh) {
                    // A level jumps to its value. A switch starts at its other end and
                    // slides across, so the change itself is what you see.
                    win.snap = true;
                    win.shownValue = OsdState.isLevel ? OsdState.value : 1 - OsdState.value;
                    win.snap = false;
                }
                win.shownValue = OsdState.value;
                pill.pulse();
            }
        }

        OsdPill {
            id: pill

            x: Tokens.spaceXl
            y: Tokens.spaceXl
            kind: OsdState.kind
            title: OsdState.title
            detail: OsdState.detail
            reading: OsdState.reading
            value: win.shownValue
            dimmed: OsdState.dimmed
            over: OsdState.over
            level: Audio.volume
            letter: OsdState.letter
            appear: win.appear
        }
    }
}

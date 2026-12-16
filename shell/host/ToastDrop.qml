// Toasts as part of the bar: the host draws the outline (a tab under the bell), this is
// what sits inside it, and how far it has come out.
import QtQuick
import qs.core
import qs.services

Item {
    id: root

    // This is the screen that has focus, and no panel is open on it
    property bool active: false
    readonly property bool want: active && NotificationServer.active.length > 0
    property real reveal: 0
    readonly property real wantW: 360 + 2 * Tokens.spaceLg
    // Kept while closing, so the outline retracts instead of vanishing with its cards
    property real wantH: 0

    width: wantW
    height: wantH
    opacity: Math.max(0, Math.min(1, (reveal - 0.3) / 0.5))

    function measure(): void {
        if (want && stack.implicitHeight > 0)
            wantH = stack.implicitHeight + Tokens.spaceMd + Tokens.tabR;
    }

    onWantChanged: {
        measure();
        anim.stop();
        anim.to = want ? 1 : 0;
        anim.duration = want ? Tokens.tabEnterMs : Tokens.tabExitMs;
        anim.start();
    }
    // A panel takes the outline at once
    onActiveChanged: if (!active) {
        anim.stop();
        reveal = 0;
    }

    Behavior on wantH {
        enabled: root.reveal > 0.9

        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    NumberAnimation {
        id: anim

        target: root
        property: "reveal"
        easing.type: Tokens.easeMove
    }

    ToastStack {
        id: stack

        x: Tokens.spaceLg
        y: Tokens.spaceSm
        width: 360
        live: root.active
        flat: true
        onImplicitHeightChanged: root.measure()
    }
}

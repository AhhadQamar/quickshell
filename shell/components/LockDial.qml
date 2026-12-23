// The lock's dial: a big dial whose middle sits in the bottom-right corner of the screen, so only a
// quarter of it shows. Two rings of fine ticks (a taller one every fifth and tenth) and one thin
// marker, and nothing else: no plate, no glow.
//
// There is no password box. Typing only turns the dial: each character clicks the outer ring round
// a little clockwise and the inner one the other way, and Backspace turns them back. While the
// password is checked the outer ring creeps round steadily. A wrong password turns the marker red
// and the rings spring back to the start, going a little past it and settling. A right one opens it
// like a safe: the two dials spin, one each way, and come to rest at nought with a tenth tick under
// the marker, where the marker gives one short click inward. Then the rings open outwards and fade
// as `leave` goes to 1. While the lock waits nothing moves.
// Angles are in degrees, clockwise from straight up.
import QtQuick
import qs.core

Item {
    id: dial

    property int typed: 0
    property bool checking: false
    property bool succeeded: false
    property bool failed: false
    // 0..1 in, 0..1 out
    property real reveal: 1
    property real leave: 0
    property color tone: Tokens.accent

    // The middle is the bottom-right corner; the outer ring reaches nearly to the top and to the middle
    // of the foot, whatever the shape of the screen
    readonly property real dialX: width
    readonly property real dialY: height
    readonly property real ringR: Math.round(Math.min(height * 0.9, width * 0.5))
    readonly property real innerR: ringR - Math.max(22, Math.round(ringR * 0.05))
    // The marker stands on the diagonal of the quarter, pointing at the middle
    readonly property real markAng: 315
    // Both rulers: ticks about 12px apart. The count is a multiple of ten so the ruler repeats every ten
    readonly property int outerCount: Math.max(40, Math.round(2 * Math.PI * ringR / 12 / 10) * 10)
    readonly property int innerCount: Math.max(40, Math.round(2 * Math.PI * innerR / 12 / 10) * 10)
    readonly property real stepO: 360 / outerCount
    readonly property real stepI: 360 / innerCount
    // Where each ruler rests, so a tenth tick stands under the marker
    readonly property real restO: markAng % (stepO * 10)
    readonly property real restI: markAng % (stepI * 10)
    readonly property int unlockMs: 800

    // The password is emptied the moment it is sent, so the dial keeps the count it had until the answer
    property int held: 0
    readonly property int dotCount: checking || succeeded ? held : typed
    onTypedChanged: if (typed > 0)
        held = typed

    // The rings click round a character at a time: the outer one two ticks clockwise, the inner one
    // three the other way. At nought once it has worked.
    property real outerBase: succeeded ? 0 : Math.min(dotCount, 64) * 2 * stepO
    property real innerBase: succeeded ? 0 : -Math.min(dotCount, 64) * 3 * stepI
    // While checking, the outer ring creeps round (one repeat a lap, so it can stop on either end)
    property real crawlU: 0
    // The safe: the dials spin (0..1) and the marker clicks in as they settle (0 at rest .. 1 in)
    property real spin: 0
    property real latch: 0

    readonly property real outerA: restO + outerBase + (1 - reveal) * 10 + crawlU * stepO * 10 + 360 * spin
    readonly property real innerA: restI + innerBase - (1 - reveal) * 14 - 720 * spin

    clip: true

    // Clicking round is quick and settles; winding back after a refusal goes a little past the start
    // and settles; the safe opening is slow and long
    Behavior on outerBase {
        NumberAnimation {
            duration: dial.succeeded ? dial.unlockMs : (dial.failed ? Tokens.enterMs : Tokens.moveMs)
            easing.type: dial.succeeded ? Easing.OutQuart : (dial.failed ? Easing.OutBack : Tokens.easeMove)
            easing.overshoot: 1.6
        }
    }
    Behavior on innerBase {
        NumberAnimation {
            duration: dial.succeeded ? dial.unlockMs : (dial.failed ? Tokens.enterMs : Tokens.moveMs)
            easing.type: dial.succeeded ? Easing.OutQuart : (dial.failed ? Easing.OutBack : Tokens.easeMove)
            easing.overshoot: 1.6
        }
    }

    NumberAnimation {
        id: crawlAnim

        target: dial
        property: "crawlU"
        from: 0
        to: 1
        duration: Tokens.ms(1200)
        loops: Animation.Infinite
        easing.type: Easing.Linear
    }
    NumberAnimation {
        id: crawlSettle

        target: dial
        property: "crawlU"
        duration: Tokens.moveMs
        easing.type: Tokens.easeMove
    }

    ParallelAnimation {
        id: spinAnim

        NumberAnimation {
            target: dial
            property: "spin"
            from: 0
            to: 1
            duration: dial.unlockMs
            easing.type: Easing.OutQuart
        }
        // The click: in quickly once the dials have all but stopped, then out
        SequentialAnimation {
            PauseAnimation {
                duration: Math.round(dial.unlockMs * 0.65)
            }
            NumberAnimation {
                target: dial
                property: "latch"
                from: 0
                to: 1
                duration: Tokens.pressMs - 10
                easing.type: Tokens.easePress
            }
            NumberAnimation {
                target: dial
                property: "latch"
                to: 0
                duration: Tokens.baseMs
                easing.type: Tokens.easeMove
            }
        }
    }

    onSucceededChanged: {
        if (succeeded) {
            spinAnim.restart();
        } else {
            spinAnim.stop();
            spin = 0;
            latch = 0;
        }
    }

    onCheckingChanged: {
        if (checking) {
            crawlSettle.stop();
            crawlU = 0;
            if (!Tokens.reduceMotion)
                crawlAnim.restart();
        } else {
            crawlAnim.stop();
            crawlSettle.from = crawlU;
            crawlSettle.to = crawlU >= 0.5 ? 1 : 0;
            crawlSettle.restart();
        }
    }

    // A hairline under each ring that its ticks hang from, so the two read as one dial. They open
    // outwards with their rings.
    Rectangle {
        width: dial.ringR * 2
        height: width
        x: dial.dialX - width / 2
        y: dial.dialY - height / 2
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Tokens.text, 0.2)
        scale: 1 + 0.14 * dial.leave
    }
    Rectangle {
        width: dial.innerR * 2
        height: width
        x: dial.dialX - width / 2
        y: dial.dialY - height / 2
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Tokens.text, 0.12)
        scale: 1 + 0.07 * dial.leave
    }

    // The outer ruler opens outwards as it leaves, a little ahead of the inner one
    LockRuler {
        dialX: dial.dialX
        dialY: dial.dialY
        r: dial.ringR
        count: dial.outerCount
        turn: dial.outerA
        open: 0.14 * dial.leave
    }
    // The inner ruler: the same a little inside and fainter, turning the other way
    LockRuler {
        dialX: dial.dialX
        dialY: dial.dialY
        r: dial.innerR
        count: dial.innerCount
        turn: dial.innerA
        ink: 0.85
        size: 0.75
        open: 0.07 * dial.leave
    }

    // The fine marker on the ruler, pointing in. It turns red after a refusal and pushes in a little
    // at the click when the dials settle.
    Rectangle {
        x: dial.dialX + dial.ringR * Math.sin(dial.markAng * Math.PI / 180) - width / 2
        y: dial.dialY - dial.ringR * Math.cos(dial.markAng * Math.PI / 180)
        width: 2
        height: 20 + 10 * dial.latch
        radius: 1
        antialiasing: true
        transformOrigin: Item.Top
        rotation: dial.markAng
        color: dial.tone

        Behavior on color {
            ColorAnimation {
                duration: Tokens.moveMs
            }
        }
    }
}

// What one screen shows while the session is locked: "the corner". A big dial in the bottom-right
// (LockDial), opposite it on the left the time at the top (LockTime) and the greeting and what is
// going on at the foot (LockFoot), over the blurred wallpaper. It draws what it is given and knows
// nothing about passwords: typing comes out as signals, and standalone/Lock owns the state.
//
// It is kept lean because it runs on every screen at once on a laptop's graphics: the wallpaper is
// blurred once at a quarter of the screen size, and each ring is drawn once into a texture and only
// ever turned.
//
// It takes the keyboard (the focus item), so whichever screen is focused can be typed on.
//   Keys: type to enter, Backspace deletes, Esc or Ctrl+U clears, Enter checks.
import QtQuick
import QtQuick.Effects
import qs.core

Item {
    id: scene

    property string wallpaper: ""
    property string modeLine: ""
    property string hour: ""
    property string minute: ""
    property string period: ""
    property string date: ""
    property string greeting: ""
    property string status: ""
    property bool statusIsError: false
    property bool checking: false
    property bool succeeded: false
    property bool failed: false
    property int length: 0
    property real shakeX: 0
    // 0..1 in, 0..1 out
    property real reveal: 1
    property real leave: 0
    property color tone: Tokens.accent

    signal typed(string text)
    signal backspace
    signal clear
    signal submit

    // The left margin of the text, the space above and below it, and the time as large as the screen allows
    readonly property int padX: Math.round(Math.max(48, width * 0.06))
    readonly property int padTop: Math.round(height * 0.13)
    readonly property int padBottom: Math.round(height * 0.12)
    readonly property int clockSize: Math.round(Math.min(height * 0.2, width * 0.115))
    // The background with a breath of the accent
    readonly property color wash: Qt.tint(Matugen.background, Qt.alpha(Tokens.accent, 0.08))
    // Secondary text, lifted a little toward the foreground so it holds on any wallpaper
    readonly property color soft: Qt.tint(Tokens.dim, Qt.alpha(Tokens.text, 0.22))

    clip: true
    focus: true

    Component.onCompleted: Qt.callLater(forceActiveFocus)

    Keys.onPressed: event => {
        const k = event.key;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        if (k === Qt.Key_Return || k === Qt.Key_Enter)
            scene.submit();
        else if (k === Qt.Key_Backspace)
            scene.backspace();
        else if (k === Qt.Key_Escape || (ctrl && k === Qt.Key_U))
            scene.clear();
        else if (!ctrl && !(event.modifiers & (Qt.AltModifier | Qt.MetaModifier)) && event.text.length > 0 && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127)
            scene.typed(event.text);
        else
            return;
        event.accepted = true;
    }

    // Pressing anywhere gives the keyboard back to the stage
    MouseArea {
        anchors.fill: parent
        onPressed: scene.forceActiveFocus()
    }

    // ---- Backdrop: the wallpaper, blurred ----------------------------------
    // A blurred picture needs no detail, so it is read and blurred at a quarter of the screen size
    // and scaled up: the same look for a sixteenth of the work. It drifts closer as the screen opens.
    Item {
        id: backdrop

        width: Math.round(scene.width / 4)
        height: Math.round(scene.height / 4)
        scale: 4 + 0.16 * scene.leave
        transformOrigin: Item.Center
        x: (scene.width - width) / 2
        y: (scene.height - height) / 2
        opacity: wall.status === Image.Ready ? 1 : 0
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1
            blurMax: 12
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.baseMs
            }
        }

        Image {
            id: wall

            anchors.fill: parent
            source: scene.wallpaper !== "" ? "file://" + scene.wallpaper : ""
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(backdrop.width, backdrop.height)
        }
    }

    // The dim over it: lighter at the top, deeper toward the foot. It lifts as the screen opens.
    Rectangle {
        anchors.fill: parent
        opacity: 1 - 0.6 * scene.leave

        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(scene.wash, 0.46)
            }
            GradientStop {
                position: 0.55
                color: Qt.alpha(scene.wash, 0.58)
            }
            GradientStop {
                position: 1
                color: Qt.alpha(scene.wash, 0.84)
            }
        }
    }

    // A deeper veil down the left, behind the text, so it reads on any wallpaper. It goes with the text.
    Rectangle {
        anchors.fill: parent
        opacity: 1 - scene.leave

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: Qt.alpha(scene.wash, 0.5)
            }
            GradientStop {
                position: 0.5
                color: Qt.alpha(scene.wash, 0.16)
            }
            GradientStop {
                position: 1
                color: Qt.alpha(scene.wash, 0)
            }
        }
    }

    // ---- The lock itself: fades in and out, rises a little, shakes after a refusal -----------------
    Item {
        anchors.fill: parent
        opacity: Math.max(0, scene.reveal * (1 - scene.leave))
        transform: Translate {
            x: scene.shakeX
            y: (1 - scene.reveal) * 8
        }

        LockDial {
            anchors.fill: parent
            typed: scene.length
            checking: scene.checking
            succeeded: scene.succeeded
            failed: scene.failed
            reveal: scene.reveal
            leave: scene.leave
            tone: scene.tone
        }

        LockTime {
            x: scene.padX
            y: scene.padTop
            modeLine: scene.modeLine
            hour: scene.hour
            minute: scene.minute
            period: scene.period
            date: scene.date
            clockSize: scene.clockSize
            tone: scene.tone
            soft: scene.soft
            transform: Translate {
                x: -16 * (1 - scene.reveal) - 24 * scene.leave
            }
        }

        LockFoot {
            x: scene.padX
            y: scene.height - scene.padBottom - height
            greeting: scene.greeting
            status: scene.status
            statusIsError: scene.statusIsError
            succeeded: scene.succeeded
            clockSize: scene.clockSize
            tone: scene.tone
            soft: scene.soft
            transform: Translate {
                x: -16 * (1 - scene.reveal) - 24 * scene.leave
            }
        }
    }
}

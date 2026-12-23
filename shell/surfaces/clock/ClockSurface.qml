// The clock: a timer, a Pomodoro, a stopwatch and alarms in one tab that hangs under the
// clock. The state lives in services/Clocks and services/Alarms, and what each view shows and
// does in services/ClockView; this file is only the interface. Right click the clock (or click
// the time-left chip beside it) to open it.
//
// Every view is the same card: the tabs, a ring with the time in it, a short curved ruler (the
// countdown in miniature), the thing read out in words, a strip of chips and the few buttons.
//   Timer      the ring drains with the time left; the chips are lengths.
//   Pomodoro   the ring drains with the phase; the chips are the cycle (done ones carry a
//              tick; choosing one switches to it, stopped).
//   Stopwatch  the ring sweeps once a minute; the last three laps are listed.
//   Alarms     the ring is the wait until the chosen alarm rings; the chips are the alarms.
//
// Keys: 1 2 3 4 (Tab) change view, Space or Enter start or pause, arrows choose a chip,
// r reset, s skip, m lap, n new alarm, d daily or once, Delete remove the alarm, - + [ ] adjust.
import QtQuick
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int contentW: 288
    // 0 -> 1 each time it opens: the rows rise in one after another
    property real intro: 0
    // A slow pulse (0..1) for the ring while something runs
    property real breath: 0
    readonly property bool hasAlarm: ClockView.alarm !== null

    // The rows rise in one after another: 0 until `from`, 1 a little later
    function rise(from: real): real {
        return Math.max(0, Math.min(1, intro * 2.2 - from));
    }

    title: "Clock"
    kind: "tab"
    modal: true
    preferredWidth: contentW + 32
    preferredHeight: col.implicitHeight + 28

    // The clock ticks fast only while this is open
    Component.onCompleted: {
        Clocks.watch(true);
        ClockView.openOn();
        intro = 1;
    }
    Component.onDestruction: Clocks.watch(false)

    Behavior on intro {
        NumberAnimation {
            duration: Tokens.enterMs + Tokens.baseMs
            easing.type: Tokens.easeMove
        }
    }

    // Slow breath, only while the tab is open
    SequentialAnimation {
        running: !Tokens.reduceMotion
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "breath"
            from: 0
            to: 1
            duration: Tokens.ambientMs * 2
            easing.type: Tokens.easeAmbient
        }
        NumberAnimation {
            target: root
            property: "breath"
            from: 1
            to: 0
            duration: Tokens.ambientMs * 2
            easing.type: Tokens.easeAmbient
        }
    }

    // The view changed: the body slides in from the side
    ParallelAnimation {
        id: slide

        NumberAnimation {
            target: bodyShift
            property: "x"
            from: 14
            to: 0
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
        NumberAnimation {
            target: body
            property: "opacity"
            from: 0.2
            to: 1
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    Connections {
        target: SurfaceState

        function onHintChanged(): void {
            if (SurfaceState.hint !== "")
                ClockView.showHinted();
        }
    }
    Connections {
        target: ClockView

        function onViewChanged(): void {
            slide.restart();
        }
    }

    Keys.onPressed: event => {
        const k = event.key;
        const once = !event.isAutoRepeat;
        const plain = event.modifiers === Qt.NoModifier;
        if (k >= Qt.Key_1 && k <= Qt.Key_4 && plain && once)
            ClockView.setView(k - Qt.Key_1);
        else if (k === Qt.Key_Tab && once)
            ClockView.setView((ClockView.view + 1) % 4);
        else if (k === Qt.Key_Backtab && once)
            ClockView.setView((ClockView.view + 3) % 4);
        else if (k === Qt.Key_Right || k === Qt.Key_Down)
            ClockView.stepChip(1);
        else if (k === Qt.Key_Left || k === Qt.Key_Up)
            ClockView.stepChip(-1);
        else if ((k === Qt.Key_Space || k === Qt.Key_Return || k === Qt.Key_Enter) && once)
            ClockView.activate();
        else if (k === Qt.Key_R && plain && once)
            ClockView.reset();
        else if (k === Qt.Key_S && plain && once && ClockView.view === 1)
            ClockView.press("skip");
        else if (k === Qt.Key_M && plain && once && ClockView.view === 2)
            ClockView.press("lap");
        else if (k === Qt.Key_N && plain && once && ClockView.view === 3)
            ClockView.addAlarm();
        else if (k === Qt.Key_D && plain && once && root.hasAlarm && ClockView.view === 3)
            ClockView.press("daily");
        else if ((k === Qt.Key_Delete || k === Qt.Key_Backspace || k === Qt.Key_X) && once && root.hasAlarm && ClockView.view === 3)
            ClockView.press("delete");
        else if (k === Qt.Key_Minus || k === Qt.Key_Underscore)
            ClockView.adjust(-1, false);
        else if (k === Qt.Key_Plus || k === Qt.Key_Equal)
            ClockView.adjust(1, false);
        else if (k === Qt.Key_BracketLeft)
            ClockView.adjust(-1, true);
        else if (k === Qt.Key_BracketRight)
            ClockView.adjust(1, true);
        else
            return;
        event.accepted = true;
    }

    Column {
        id: col

        x: Tokens.spaceXl
        y: 14
        width: root.contentW
        spacing: Tokens.spaceMd

        // ---- Tabs ----------------------------------------------------------
        GlassTabs {
            labels: ClockView.viewLabels
            selected: ClockView.view
            opacity: root.rise(0)
            onPicked: index => ClockView.setView(index)
        }

        // Everything under the tabs slides in when the view changes
        Column {
            id: body

            width: parent.width
            spacing: Tokens.spaceMd
            transform: Translate {
                id: bodyShift
            }

            // ---- The ring: the time, in a glass disc ringed in the accent -----
            Item {
                width: parent.width
                height: 124
                opacity: root.rise(0.1)
                transform: Translate {
                    y: (1 - root.rise(0.1)) * 8
                }

                ClockRing {
                    anchors.centerIn: parent
                    frac: ClockView.ring
                    tint: ClockView.tint
                    running: ClockView.counting
                    dimmed: ClockView.dimmed
                    intro: root.intro
                    breath: root.breath
                    time: ClockView.readout
                    sub: ClockView.sub
                }
            }

            // ---- The ruler: the countdown in miniature --------------------------
            ArcRuler {
                width: parent.width
                height: 30
                mark: ClockView.mark
                tint: ClockView.tint
                glide: ClockView.view !== 2
            }

            // ---- Read out in words, as the calendar's footer does ---------------
            Column {
                width: parent.width
                spacing: Tokens.spaceXs
                opacity: root.rise(0.4)

                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: ClockView.title
                    elide: Text.ElideRight
                    color: ClockView.counting ? ClockView.tint : Tokens.text
                    font.pixelSize: Tokens.fsLg
                    font.bold: true

                    Behavior on color {
                        ColorAnimation {
                            duration: Tokens.fadeMs
                        }
                    }
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: ClockView.note
                    elide: Text.ElideRight
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsChip
                    font.letterSpacing: 1.4
                    font.capitalization: Font.AllUppercase
                }
            }

            // ---- The strip: lengths, phases, alarms or laps ----------------------
            // The same height in every view, so the card never changes height between tabs
            Item {
                width: parent.width
                height: 54
                opacity: root.rise(0.6)
                transform: Translate {
                    y: (1 - root.rise(0.6)) * 8
                }

                // Timer: the lengths
                Flow {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    spacing: Tokens.spaceXs
                    visible: ClockView.view === 0

                    Repeater {
                        model: ClockView.timerMins

                        delegate: PickChip {
                            required property int modelData

                            text: modelData >= 60 && modelData % 60 === 0 ? modelData / 60 + "h" : String(modelData)
                            selected: modelData === Math.round(Clocks.tmrTotal / 60000)
                            onClicked: ClockView.pickTimer(modelData)
                        }
                    }
                }

                // Pomodoro: the cycle, in order
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Tokens.spaceXs
                    visible: ClockView.view === 1

                    Repeater {
                        model: ClockView.cycle

                        delegate: PickChip {
                            id: phaseChip

                            required property int index
                            readonly property string phase: ClockView.phaseOf(index)

                            implicitWidth: (root.contentW - (ClockView.cycle - 1) * Tokens.spaceXs) / ClockView.cycle
                            text: String(Math.round(Clocks.phaseMs(phase) / 60000))
                            tone: phase === "focus" ? Tokens.accent : Tokens.ok
                            selected: index === ClockView.pomIndex
                            done: index < ClockView.pomIndex
                            onClicked: ClockView.switchPhase(index)
                        }
                    }
                }

                // Stopwatch: the last three laps, newest first
                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    spacing: 2
                    visible: ClockView.view === 2

                    Repeater {
                        model: ClockView.lapRows

                        delegate: Item {
                            required property var modelData

                            width: parent.width
                            height: 16

                            Label {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Lap " + modelData.n
                                color: Tokens.dim
                                font.pixelSize: Tokens.fsChip
                            }
                            Label {
                                anchors.centerIn: parent
                                text: ClockFormat.watch(modelData.split)
                                font.pixelSize: Tokens.fsMeta
                                font.bold: true
                            }
                            Label {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: ClockFormat.watch(modelData.total)
                                color: Tokens.dim
                                font.pixelSize: Tokens.fsChip
                            }
                        }
                    }
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        visible: Clocks.laps.length === 0
                        topPadding: 16
                        text: "Laps show up here"
                        color: Qt.alpha(Tokens.dim, 0.7)
                        font.pixelSize: Tokens.fsChip
                    }
                }

                // Alarms: one chip each, and a "+" to add
                Flow {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    spacing: Tokens.spaceXs
                    visible: ClockView.view === 3

                    Repeater {
                        model: ClockView.alarmOrder

                        delegate: PickChip {
                            required property int modelData

                            implicitWidth: 52
                            text: ClockView.clockText(Alarms.alarms[modelData].min, false)
                            selected: modelData === ClockView.alarmIndex
                            faint: !Alarms.alarms[modelData].on
                            onClicked: ClockView.selAlarm = modelData
                        }
                    }
                    PickChip {
                        visible: Alarms.alarms.length < 8
                        implicitWidth: 30
                        text: "+"
                        onClicked: ClockView.addAlarm()
                    }
                }
            }

            // ---- The few things you can do ---------------------------------------
            Row {
                id: controls

                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Tokens.spaceMd
                // If the row is ever wider than the card it shrinks to fit
                scale: Math.min(1, root.contentW / Math.max(1, controls.implicitWidth))
                opacity: root.rise(0.8)
                transform: Translate {
                    y: (1 - root.rise(0.8)) * 8
                }

                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: (ClockView.view === 0 && !Clocks.tmrRunning) || (ClockView.view === 3 && root.hasAlarm)
                    glyph: Icons.minus
                    onClicked: ClockView.adjust(-1, false)
                }
                TextButton {
                    compact: true
                    primary: true
                    visible: ClockView.mainLabel !== ""
                    text: ClockView.mainLabel
                    onClicked: ClockView.activate()
                }
                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: (ClockView.view === 0 && !Clocks.tmrRunning) || (ClockView.view === 3 && root.hasAlarm)
                    glyph: Icons.plus
                    onClicked: ClockView.adjust(1, false)
                }
                TextButton {
                    compact: true
                    visible: ClockView.view === 2 && Clocks.swRunning
                    text: "Lap"
                    onClicked: ClockView.press("lap")
                }
                TextButton {
                    compact: true
                    visible: ClockView.view === 1
                    text: "Skip"
                    onClicked: ClockView.press("skip")
                }
                TextButton {
                    compact: true
                    visible: (ClockView.view === 0 && (Clocks.tmrRunning || Clocks.tmrLeft < Clocks.tmrTotal)) || (ClockView.view === 1 && (Clocks.pomRunning || Clocks.pomLeft < Clocks.pomTotal)) || (ClockView.view === 2 && Clocks.swElapsed > 0)
                    text: "Reset"
                    onClicked: ClockView.reset()
                }
                // An alarm: every day, or just the next time
                TextButton {
                    compact: true
                    visible: ClockView.view === 3 && root.hasAlarm
                    primary: root.hasAlarm && ClockView.alarm.daily
                    text: root.hasAlarm && ClockView.alarm.daily ? "Daily" : "Once"
                    onClicked: ClockView.press("daily")
                }
                TextButton {
                    compact: true
                    visible: ClockView.view === 3 && root.hasAlarm
                    text: "Delete"
                    onClicked: ClockView.press("delete")
                }
            }
        }
    }
}

// The clock: a timer, a Pomodoro, a stopwatch and alarms in one tab that hangs under the
// clock. The state lives in services/Clocks and services/Alarms; this file is only the
// interface. Right click the clock (or click the time-left chip beside it) to open it.
//
// Every view is the same card: a ring with the time in it, a few words, a strip of chips
// to choose from, and the few buttons.
//   Timer      the ring drains with the time left; the chips are lengths.
//   Pomodoro   the ring drains with the phase; the chips are the cycle (done ones carry
//              a tick; choosing one switches to it, stopped).
//   Stopwatch  the ring sweeps once a minute; the last three laps are listed.
//   Alarms     the ring is the wait until the chosen alarm rings; the chips are the alarms.
//
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    property bool showHelp: false

    readonly property var shortcuts: [
        {
            "k": ["1", "…", "4"],
            "d": "Timer, Pomodoro, stopwatch, alarms (Tab too)"
        },
        {
            "k": ["Space", "↵"],
            "d": "Start or pause (alarms: on or off)"
        },
        {
            "k": ["←", "→"],
            "d": "Previous, next chip"
        },
        {
            "k": ["R"],
            "d": "Reset"
        },
        {
            "k": ["S"],
            "d": "Skip the Pomodoro phase"
        },
        {
            "k": ["M"],
            "d": "Mark a lap"
        },
        {
            "k": ["N"],
            "d": "New alarm, an hour from now"
        },
        {
            "k": ["D"],
            "d": "Alarm: daily or once"
        },
        {
            "k": ["Del"],
            "d": "Remove the alarm"
        },
        {
            "k": ["−", "+"],
            "d": "Timer 1 min, alarm 5 min"
        },
        {
            "k": ["[", "]"],
            "d": "Timer 5 min, alarm 1 hour"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]

    title: "Clock"
    kind: "tab"
    modal: true
    preferredWidth: 336
    preferredHeight: col.implicitHeight + 28

    // The clock ticks fast only while this is open
    Component.onCompleted: {
        Clocks.watch(true);
        ClockView.openOn();
    }
    Component.onDestruction: Clocks.watch(false)

    Connections {
        target: SurfaceState

        function onHintChanged(): void {
            if (SurfaceState.hint !== "")
                ClockView.showHinted();
        }
    }

    Keys.onPressed: event => {
        const k = event.key;
        const once = !event.isAutoRepeat;
        if (event.text === "?")
            showHelp = !showHelp;
        else if (k >= Qt.Key_1 && k <= Qt.Key_4)
            ClockView.setView(k - Qt.Key_1);
        else if (k === Qt.Key_Tab)
            ClockView.setView((ClockView.view + 1) % 4);
        else if (k === Qt.Key_Backtab)
            ClockView.setView((ClockView.view + 3) % 4);
        else if ((k === Qt.Key_Space || k === Qt.Key_Return || k === Qt.Key_Enter) && once)
            ClockView.activate();
        else if (k === Qt.Key_Left)
            ClockView.stepChip(-1);
        else if (k === Qt.Key_Right)
            ClockView.stepChip(1);
        else if (k === Qt.Key_R && once)
            ClockView.reset();
        else if (k === Qt.Key_S && once && ClockView.view === 1)
            ClockView.press("skip");
        else if (k === Qt.Key_M && once && ClockView.view === 2)
            ClockView.press("lap");
        else if (k === Qt.Key_N && once)
            ClockView.addAlarm();
        else if (k === Qt.Key_D && once && ClockView.alarm && ClockView.view === 3)
            ClockView.press("daily");
        else if ((k === Qt.Key_Delete || k === Qt.Key_Backspace || k === Qt.Key_X) && once && ClockView.view === 3 && ClockView.alarm)
            ClockView.press("delete");
        else if (k === Qt.Key_Minus)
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

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Tokens.spaceXl
        anchors.rightMargin: Tokens.spaceXl
        anchors.topMargin: Tokens.spaceLg + 2
        spacing: Tokens.spaceMd

        PanelHeader {
            title: "Clock"
            status: Clocks.busy ? "Running" : ""
            statusColor: Tokens.accent
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp
        }

        ShortcutSheet {
            visible: root.showHelp
            shortcuts: root.shortcuts
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: !root.showHelp
            spacing: Tokens.spaceMd

            TabStrip {
                Layout.fillWidth: true
                labels: ClockView.viewLabels
                selected: ClockView.view
                onPicked: index => ClockView.setView(index)
            }

            RingGauge {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Tokens.spaceSm
                value: ClockView.ring
                tint: ClockView.tint

                Column {
                    spacing: 2

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: ClockView.readout
                        font.pixelSize: Tokens.fsReadout
                        font.weight: Font.DemiBold
                    }
                    Caption {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: ClockView.words
                    }
                    Caption {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: ClockView.detail !== ""
                        text: ClockView.detail
                    }
                }
            }

            // The countdown in miniature: the marker stands where the time has got to
            ArcRuler {
                Layout.fillWidth: true
                Layout.preferredHeight: 30
                mark: ClockView.mark
                tint: ClockView.tint
                glide: ClockView.view !== 2
            }

            // The chips, or the laps: always the same height, so the tab keeps its size
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 60

                ChipStrip {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    model: ClockView.chips
                    onPicked: index => ClockView.pickChip(index)
                }

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    visible: ClockView.view === 2
                    spacing: 2

                    Label {
                        visible: ClockView.lapRows.length === 0
                        text: "Marked laps show here"
                        color: Tokens.dim
                        font.pixelSize: Tokens.fsMeta
                    }
                    Repeater {
                        model: ClockView.lapRows

                        RowLayout {
                            required property var modelData

                            width: parent.width
                            spacing: Tokens.spaceLg

                            Caption {
                                text: "Lap " + parent.modelData.n
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            Label {
                                text: ClockFormat.watch(parent.modelData.split)
                                font.pixelSize: Tokens.fsMeta
                            }
                            Label {
                                text: ClockFormat.watch(parent.modelData.total)
                                color: Tokens.dim
                                font.pixelSize: Tokens.fsMeta
                            }
                        }
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                Layout.preferredHeight: 56
                spacing: Tokens.spaceSm

                Repeater {
                    model: ClockView.buttons

                    Pill {
                        required property var modelData

                        text: modelData.text
                        active: modelData.active === true
                        critical: modelData.critical === true
                        onClicked: ClockView.press(modelData.id)
                    }
                }
            }
        }
    }
}

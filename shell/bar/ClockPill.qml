// Time and date for the left of the bar. Click the time for the clock panel (timer, Pomodoro,
// stopwatch, alarms) and the date for the calendar; a right click opens the other one.
//
// The dial in miniature: a glass capsule reads the time out (the date beside it as a small
// uppercase, letter-spaced head line), and a short ruler curves over it. The ruler is today:
// its accent marker stands where the day has got to. The ticks beside the marker rise.
//
// While a panel is open the capsule takes the accent (outline, soft tint and the dot), the
// half that opened it lights up and a 2px underline breathes under that half, gliding across
// if the other one opens. The breath only runs while a panel is open. When the minute
// changes, the time slides up into place instead of just swapping.
import QtQuick
import Quickshell
import qs.core
import qs.components
import qs.services

Item {
    id: root

    readonly property bool clockOpen: SurfaceState.current === "clock"
    readonly property bool calendarOpen: SurfaceState.current === "calendar"
    readonly property bool open: clockOpen || calendarOpen
    // 0..1..0 while open: the underline breathes with it
    property real breath: 0
    // How far through the day it is, 0..1 (the ruler's marker follows it)
    readonly property real dayFraction: (clock.date.getHours() * 60 + clock.date.getMinutes()) / 1440
    // Where the time ends and the date begins, in this item's coordinates
    readonly property real splitX: glass.x + row.x + dot.x + dot.width / 2
    readonly property bool overDate: hover.hovered && hover.point.position.x >= splitX

    // Where the capsule's centre is in the window: the clock and calendar tabs hang under it
    function centerX(): real {
        return root.mapToItem(null, glass.x + glass.width / 2, 0).x;
    }

    function pick(name: string): void {
        SurfaceState.toggleAt(name, centerX());
    }

    implicitHeight: Tokens.barH
    // The capsule stands spaceLg from the bar's left end; the rest is air before the workspaces
    implicitWidth: glass.implicitWidth + Tokens.spaceLg + Tokens.spaceMd

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // The minute changed: the time rises a few pixels and fades in
    ParallelAnimation {
        id: roll

        NumberAnimation {
            target: timeShift
            property: "y"
            from: 5
            to: 0
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
        NumberAnimation {
            target: timeText
            property: "opacity"
            from: 0.2
            to: 1
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    // Breath, only while a panel is open
    SequentialAnimation {
        running: root.open && !Tokens.reduceMotion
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

    // The day as a ruler, over the capsule
    BarRuler {
        anchors.left: glass.left
        anchors.right: glass.right
        y: 2
        markX: inset + root.dayFraction * (width - inset * 2)
    }

    Rectangle {
        id: glass

        x: Tokens.spaceLg
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: Tokens.chip
        implicitWidth: row.implicitWidth + Tokens.spaceLg * 2
        radius: height / 2
        antialiasing: true
        scale: tap.pressed ? 0.97 : 1
        color: root.open ? Qt.alpha(Tokens.accent, Tokens.tintAlpha) : (hover.hovered ? Tokens.hoverFill : Tokens.well)
        border.width: 1
        border.color: root.open ? Qt.alpha(Tokens.accent, 0.6) : Tokens.outline

        Behavior on color {
            ColorAnimation {
                duration: Tokens.baseMs
            }
        }
        Behavior on border.color {
            ColorAnimation {
                duration: Tokens.baseMs
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Tokens.pressMs
                easing.type: Tokens.easePress
            }
        }

        EdgeLight {
            corner: glass.height
        }

        Row {
            id: row

            anchors.centerIn: parent
            spacing: Tokens.spaceMd

            Label {
                id: timeText

                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, Config.clock12h ? "h:mm AP" : "HH:mm")
                color: root.clockOpen ? Tokens.accent : Tokens.text
                font.pixelSize: Tokens.fsLg
                font.bold: true
                onTextChanged: roll.restart()

                transform: Translate {
                    id: timeShift
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Tokens.baseMs
                    }
                }
            }

            Rectangle {
                id: dot

                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 3
                radius: 1.5
                color: root.open ? Tokens.accent : Tokens.dim

                Behavior on color {
                    ColorAnimation {
                        duration: Tokens.baseMs
                    }
                }
            }

            // The head line: small, uppercase, letter-spaced. Hover brings it up from its muted grey.
            Label {
                id: dateText

                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, "ddd d MMM").toUpperCase()
                color: root.calendarOpen ? Tokens.accent : (root.overDate ? Tokens.text : Tokens.dim)
                font.pixelSize: Tokens.fsChip
                font.letterSpacing: 1

                Behavior on color {
                    ColorAnimation {
                        duration: Tokens.baseMs
                    }
                }
            }
        }
    }

    // Underline under the capsule, under whichever half is open
    Item {
        // The half that is open (the time while neither is, so it rests there)
        readonly property Item half: root.calendarOpen && !root.clockOpen ? dateText : timeText

        x: glass.x + row.x + half.x + half.width / 2 - width / 2
        anchors.top: glass.bottom
        anchors.topMargin: Tokens.spaceXs
        width: 30
        height: 2
        opacity: root.open ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
        Behavior on x {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: 20 + 10 * root.breath
            height: 2
            radius: 1
            color: Tokens.accent
            opacity: 0.55 + 0.4 * root.breath
        }
    }

    // The whole bar-high column is the target, not just the capsule
    TapHandler {
        id: tap

        onTapped: point => root.pick(point.position.x < root.splitX ? "clock" : "calendar")
    }
    // Right click: the other one of the two
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: point => root.pick(point.position.x < root.splitX ? "calendar" : "clock")
    }
    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }
}

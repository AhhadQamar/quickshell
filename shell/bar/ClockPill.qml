// Time and date in one pill that grows with its text.
import QtQuick
import Quickshell
import qs.core
import qs.components
import qs.services

Rectangle {
    id: root

    implicitWidth: content.width + 24
    implicitHeight: Tokens.chip
    radius: height / 2
    color: Tokens.fill
    border.width: 1
    border.color: area.containsMouse ? Tokens.outlineHi : Tokens.outline

    Behavior on border.color {
        ColorAnimation {
            duration: Tokens.baseMs
        }
    }

    // Where the pill's centre is in the window: the clock and calendar tabs hang under it
    function centerX(): real {
        return root.mapToItem(null, root.width / 2, 0).x;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Click: the calendar. Right click: the clock (timer, Pomodoro, stopwatch, alarms).
    MouseArea {
        id: area

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => SurfaceState.toggleAt(mouse.button === Qt.RightButton ? "clock" : "calendar", root.centerX())
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 8

        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, Config.clock12h ? "h:mm AP" : "HH:mm")
            font.weight: Font.DemiBold
            font.pixelSize: Tokens.fsPill
        }
        Caption {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "ddd d MMM")
            font.pixelSize: Tokens.fsTiny
        }
    }
}

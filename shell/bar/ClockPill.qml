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
    border.color: Tokens.outline

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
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

// A short message that drops in over the top of the list and fades away: a tick for what went
// well ("Added 2 downloads"), a warning mark in red for what did not ("Already in the list").
// It does not take room: the panel keeps its size while it shows.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    property string text: ""
    property bool bad: false
    // The widest it may get
    property real maxWidth: 520
    // Kept while it fades out, after the message itself is gone
    property string shownText: ""
    readonly property bool on: text !== ""

    onTextChanged: if (text !== "")
        shownText = text

    implicitWidth: Math.min(maxWidth, row.implicitWidth + 28)
    implicitHeight: 34
    radius: height / 2
    color: Tokens.surface
    border.width: 1
    border.color: bad ? Qt.alpha(Tokens.critical, 0.55) : Tokens.outlineHi
    opacity: on ? 1 : 0
    visible: opacity > 0.01
    transform: Translate {
        y: root.on ? 0 : -8

        Behavior on y {
            NumberAnimation {
                duration: Tokens.baseMs
                easing.type: Tokens.easeMove
            }
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Tokens.fadeMs
        }
    }

    RowLayout {
        id: row

        anchors.centerIn: parent
        width: root.width - 28
        spacing: Tokens.spaceMd

        Icon {
            text: root.bad ? Icons.warning : Icons.check
            tint: root.bad ? Tokens.critical : Tokens.ok
            font.pixelSize: Tokens.fsBody
        }
        Label {
            Layout.fillWidth: true
            text: root.shownText
            color: root.bad ? Tokens.critical : Tokens.text
            elide: Text.ElideRight
        }
    }
}

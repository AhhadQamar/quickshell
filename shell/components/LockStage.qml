// What one screen shows while the session is locked: the wallpaper under a dark wash, the time and
// date, a greeting, a field that fills with a dot for every character typed, and one line saying
// what is going on. It draws what it is given and knows nothing about passwords: typing comes out
// as signals, and standalone/Lock owns the state. It takes the keyboard (the focus item), so
// whichever screen has the pointer can be typed on.
//   Keys: type to enter, Backspace deletes, Esc or Ctrl+U clears, Enter checks.
import QtQuick
import qs.core

Item {
    id: root

    property string wallpaper: ""
    property string modeLine: ""
    property string timeText: ""
    property string periodText: ""
    property string dateText: ""
    property string greeting: ""
    property string status: ""
    property bool statusIsError: false
    property bool checking: false
    property bool succeeded: false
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

    opacity: Math.max(0, reveal * (1 - leave))
    focus: true

    Component.onCompleted: forceActiveFocus()

    Keys.onPressed: event => {
        const k = event.key;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        if (k === Qt.Key_Return || k === Qt.Key_Enter)
            root.submit();
        else if (k === Qt.Key_Backspace)
            root.backspace();
        else if (k === Qt.Key_Escape || (ctrl && k === Qt.Key_U))
            root.clear();
        else if (!ctrl && !(event.modifiers & (Qt.AltModifier | Qt.MetaModifier)) && event.text.length > 0 && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127)
            root.typed(event.text);
        else
            return;
        event.accepted = true;
    }

    // The screen is shown until the wallpaper has loaded
    Rectangle {
        anchors.fill: parent
        color: Tokens.surface
    }
    Image {
        anchors.fill: parent
        source: root.wallpaper !== "" ? "file://" + root.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize.width: 1920
        opacity: status === Image.Ready ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.baseMs
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Tokens.surface, 0.72)
    }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -parent.height * 0.04
        spacing: Tokens.spaceMd

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.modeLine
            color: Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }
        // The time, with AM or PM small beside it
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: timeLabel.width + (root.periodText !== "" ? periodLabel.width + Tokens.spaceMd : 0)
            height: timeLabel.height

            Label {
                id: timeLabel

                text: root.timeText
                font.pixelSize: Tokens.fsHuge * 2
                font.weight: Font.Light
                font.letterSpacing: -2
            }
            Label {
                id: periodLabel

                x: timeLabel.width + Tokens.spaceMd
                y: parent.height - height - Tokens.spaceXl
                visible: root.periodText !== ""
                text: root.periodText
                color: Tokens.dim
                font.pixelSize: Tokens.fsLg
            }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.dateText
            color: Tokens.dim
            font.pixelSize: Tokens.fsLg
        }
        Item {
            width: 1
            height: Tokens.spaceXl
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.greeting
            font.pixelSize: Tokens.fsDisplay
            font.weight: Font.Light
        }

        // The field: a dot for every character, shaking after a refusal
        Rectangle {
            id: field

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: root.shakeX
            width: 300
            height: 46
            radius: height / 2
            color: Tokens.well
            border.width: 1
            border.color: root.statusIsError ? Qt.alpha(root.tone, 0.7) : (root.length > 0 || root.checking || root.succeeded ? Qt.alpha(root.tone, 0.55) : Tokens.outline)

            Behavior on border.color {
                ColorAnimation {
                    duration: Tokens.baseMs
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: 6
                // Past 18 the row stops growing and shows the last ones
                Repeater {
                    model: Math.min(root.length, 18)

                    delegate: Rectangle {
                        width: 8
                        height: 8
                        radius: 4
                        color: root.statusIsError ? root.tone : Tokens.text
                    }
                }
            }
            Label {
                anchors.centerIn: parent
                visible: root.length === 0 && !root.checking && !root.succeeded
                text: "Password"
                color: Tokens.dim
                font.pixelSize: Tokens.fsMeta
            }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.status
            color: root.statusIsError ? Tokens.critical : (root.succeeded ? Tokens.ok : Tokens.dim)
            font.pixelSize: Tokens.fsMeta
        }
    }
}

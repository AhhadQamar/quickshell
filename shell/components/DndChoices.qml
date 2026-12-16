// How long to stay silent: shown in the notification centre while do not disturb is
// on. next() steps through the choices from the keyboard (and switches it on).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components

RowLayout {
    id: root

    // Do not disturb: on, and until when (ms since epoch; 0 = until switched off)
    property bool on: false
    property double until: 0
    property bool clock12h: false

    // A duration was chosen, in minutes; 0 = until switched off
    signal chosen(int minutes)

    // In minutes; 0 = until switched off
    readonly property var choices: [
        {
            "text": "30 min",
            "minutes": 30
        },
        {
            "text": "1 hour",
            "minutes": 60
        },
        {
            "text": "3 hours",
            "minutes": 180
        },
        {
            "text": "Until off",
            "minutes": 0
        }
    ]
    // Where next() is in that list
    property int step: 0
    readonly property string status: root.until > 0 ? "Silent until " + Qt.formatTime(new Date(root.until), root.clock12h ? "h:mm AP" : "HH:mm") : "Do not disturb"

    function choose(i: int): void {
        step = i;
        chosen(choices[i].minutes);
    }

    function next(): void {
        choose(on ? (step + 1) % choices.length : 0);
    }

    visible: on
    spacing: Tokens.spaceXl + Tokens.spaceXs

    Repeater {
        model: root.choices

        TextAction {
            required property var modelData
            required property int index

            text: modelData.text
            // A timed one shows its end in the header instead
            active: modelData.minutes === 0 && root.until === 0
            onClicked: root.choose(index)
        }
    }
}

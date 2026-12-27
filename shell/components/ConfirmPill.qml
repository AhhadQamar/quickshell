// A pill for something that cannot be undone: the first press asks, a second within a few
// seconds does it. press() does the same from the keyboard.
import QtQuick
import qs.core

Pill {
    id: root

    property string label: ""
    property bool armed: false

    signal confirmed

    function press(): void {
        if (!armed) {
            armed = true;
            disarm.restart();
            return;
        }
        armed = false;
        confirmed();
    }

    text: armed ? "Press again" : label
    active: armed
    onClicked: press()

    Timer {
        id: disarm

        interval: 3000
        onTriggered: root.armed = false
    }
}

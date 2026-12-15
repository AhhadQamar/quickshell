// The keys of the screenshot tool: tab and the arrows turn the dial, 1 to 3 jump, c and s choose where it goes,
// ctrl and the arrows nudge the region (shift is ten pixels), enter captures, escape closes.
import QtQuick
import qs.core

Item {
    id: keys

    required property var shot

    anchors.fill: parent
    focus: shot.isOpen
    Keys.onPressed: event => {
        if (shot.capturing)
            return;
        const k = event.key;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const step = shift ? 10 : 1;
        if (k === Qt.Key_Escape)
            shot.close();
        else if (k === Qt.Key_Return || k === Qt.Key_Enter)
            shot.capture();
        else if (ctrl && k === Qt.Key_Left)
            shot.nudge(-step, 0);
        else if (ctrl && k === Qt.Key_Right)
            shot.nudge(step, 0);
        else if (ctrl && k === Qt.Key_Up)
            shot.nudge(0, -step);
        else if (ctrl && k === Qt.Key_Down)
            shot.nudge(0, step);
        else if (k === Qt.Key_Right || k === Qt.Key_Down || k === Qt.Key_L || k === Qt.Key_J || k === Qt.Key_Tab)
            shot.turn(1);
        else if (k === Qt.Key_Left || k === Qt.Key_Up || k === Qt.Key_H || k === Qt.Key_K || k === Qt.Key_Backtab)
            shot.turn(-1);
        else if (k >= Qt.Key_1 && k < Qt.Key_1 + shot.modes.length)
            shot.mode = k - Qt.Key_1;
        else if (k === Qt.Key_C)
            shot.toggleCopy();
        else if (k === Qt.Key_S)
            shot.toggleSave();
    }
}

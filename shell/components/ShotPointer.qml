// The pointer: what you point at, what you drag, the right button.
import QtQuick
import qs.core

// The pointer: what you point at, what you drag. The stage below
// swallows its own clicks.
MouseArea {
    required property var shot

    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: shot.cursorFor(shot.dragging ? shot.grab : shot.hoverGrab)
    onPositionChanged: mouse => {
        shot.px = mouse.x;
        shot.py = mouse.y;
        shot.noSnap = (mouse.modifiers & Qt.AltModifier) !== 0;
        if (pressed && shot.dragging)
            shot.dragTo(mouse.x, mouse.y);
        else {
            shot.hoverGrab = shot.hitAt(mouse.x, mouse.y);
            shot.hoverAt(mouse.x, mouse.y);
        }
    }
    onPressed: mouse => {
        shot.px = mouse.x;
        shot.py = mouse.y;
        shot.noSnap = (mouse.modifiers & Qt.AltModifier) !== 0;
        if (mouse.button === Qt.LeftButton)
            shot.pressAt(mouse.x, mouse.y);
    }
    onReleased: mouse => {
        if (mouse.button === Qt.LeftButton && shot.dragging)
            shot.release();
    }
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) {
            if (shot.mode === 0 && shot.hasSel)
                shot.clearSel();
            else
                shot.close();
        } else if (shot.mode !== 0) {
            shot.capture();
        }
    }
    onDoubleClicked: mouse => {
        if (mouse.button === Qt.LeftButton && shot.mode === 0 && shot.hasSel)
            shot.capture();
    }
}

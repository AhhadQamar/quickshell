// What a key does in the music panel. The panel has two views: the player ("now") and the
// library. `panel` is the surface (which view, help, lyrics), `b` the browser, `actions` what
// is done with a row. handle() sets event.accepted on the keys it takes; the rest are typed
// into the search field, which is what opens the library from the player.
import QtQuick
import qs.core
import qs.services

QtObject {
    id: root

    required property var panel
    required property var b
    required property var actions

    // Keys with Ctrl, Alt or Shift; true when the key was one of them
    function chord(event: var): bool {
        const k = event.key;
        const enter = k === Qt.Key_Return || k === Qt.Key_Enter;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        // On the player there is no row, so the row keys do nothing there
        const listed = panel.view === "library";
        if (ctrl && !alt) {
            if (enter) {
                if (listed)
                    actions.open();
            } else if (k === Qt.Key_Space)
                Music.playPause();
            else if (k === Qt.Key_M)
                Music.toggleMute();
            else if (k === Qt.Key_S)
                Music.toggleShuffle();
            else if (k === Qt.Key_R)
                Music.cycleRepeat();
            else if (k === Qt.Key_E)
                MusicSleep.cycle();
            else if (k === Qt.Key_Y)
                panel.toggleLyrics();
            else if ((k === Qt.Key_Up || k === Qt.Key_Down) && panel.lyricsOn)
                panel.moveLyrics(k === Qt.Key_Up ? -1 : 1);
            else if (k === Qt.Key_J) {
                panel.showLibrary();
                b.jumpToPlaying();
            } else if (k === Qt.Key_Z)
                MusicQueue.undoRemove();
            else if (k === Qt.Key_L)
                actions.like();
            else if (k === Qt.Key_A)
                panel.addToPlaylist();
            else if (k === Qt.Key_D)
                actions.download(shift);
            else if (k === Qt.Key_T && listed && b.tab === 3 && b.opened === null)
                MusicNet.cycleKind();
            else if (k >= Qt.Key_1 && k <= Qt.Key_5) {
                panel.showLibrary();
                b.setTab(k - Qt.Key_1);
            } else
                return false;
            return true;
        }
        if (alt && !ctrl) {
            if (k === Qt.Key_Left)
                Music.prev();
            else if (k === Qt.Key_Right)
                Music.next();
            else if (k === Qt.Key_Up && listed)
                actions.moveEntry(-1);
            else if (k === Qt.Key_Down && listed)
                actions.moveEntry(1);
            else if (enter && listed)
                actions.queueSel("next");
            else
                return false;
            return true;
        }
        if (shift && !ctrl && !alt) {
            if (k === Qt.Key_Left)
                Music.seekBy(-10);
            else if (k === Qt.Key_Right)
                Music.seekBy(10);
            else if (k === Qt.Key_Up)
                Music.nudge(1);
            else if (k === Qt.Key_Down)
                Music.nudge(-1);
            else if (enter && listed)
                actions.queueSel("queue");
            else
                return false;
            return true;
        }
        return false;
    }

    function handle(event: var): void {
        const k = event.key;
        const empty = !panel.typed;
        const intent = Nav.read(event, true);
        if (k === Qt.Key_Escape) {
            panel.stepOut();
        } else if (panel.showHelp) {
            // While the sheet is up only "?" and Esc do anything
            if (event.text === "?")
                panel.showHelp = false;
        } else if (event.text === "?" && empty) {
            panel.showHelp = true;
        } else if (chord(event)) {
            // handled
        } else if (k === Qt.Key_Space && empty && Nav.plain(event)) {
            Music.playPause();
        } else if (panel.view === "now") {
            // Any way of moving opens the library
            if (intent === "")
                return;
            panel.showLibrary();
        } else if (intent === "up" || intent === "prev") {
            b.move(-1);
        } else if (intent === "down" || intent === "next") {
            b.move(1);
        } else if ((intent === "left" || intent === "right") && empty) {
            b.setTab(b.tab + (intent === "right" ? 1 : -1));
        } else if (intent === "accept") {
            actions.activate();
        } else if (k === Qt.Key_PageDown) {
            b.move(5);
        } else if (k === Qt.Key_PageUp) {
            b.move(-5);
        } else if (k === Qt.Key_Backspace && empty && actions.goBack()) {
            // stepped back
        } else if (k === Qt.Key_Delete) {
            actions.remove();
        } else {
            return;
        }
        event.accepted = true;
    }
}

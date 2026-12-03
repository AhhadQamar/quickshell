pragma Singleton
import QtQuick
import Quickshell

// The one keyboard vocabulary of every panel. A panel asks Nav.read(event) what a key press
// means and acts on the answer, so the same keys do the same thing everywhere:
//   up / down / left / right   the arrow keys, and K / J / H / L next to them
//   next / prev                Tab and Shift+Tab (a list steps down / up, a grid right / left)
//   accept                     Return, and the Enter on the number pad
//   help                       "?" (shows or hides the panel's shortcut sheet)
// Keys held with Ctrl, Alt or Meta mean nothing here: they belong to the panel or the system.
// A panel with a search field passes typing = true: letters and "?" are text there, so only
// the arrows, Tab and Enter navigate. Never put curly braces above "pragma Singleton".

Singleton {
    // True for a key that is not part of a shortcut chord
    function plain(event): bool {
        return !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
    }

    function read(event, typing: bool): string {
        if (!plain(event))
            return "";
        if (!typing && (event.key === Qt.Key_Question || event.text === "?"))
            return "help";
        switch (event.key) {
        case Qt.Key_Up:
            return "up";
        case Qt.Key_Down:
            return "down";
        case Qt.Key_Left:
            return "left";
        case Qt.Key_Right:
            return "right";
        case Qt.Key_Tab:
            return "next";
        case Qt.Key_Backtab:
            return "prev";
        case Qt.Key_Return:
        case Qt.Key_Enter:
            return "accept";
        }
        if (typing)
            return "";
        switch (event.key) {
        case Qt.Key_K:
            return "up";
        case Qt.Key_J:
            return "down";
        case Qt.Key_H:
            return "left";
        case Qt.Key_L:
            return "right";
        }
        return "";
    }

    // Rows for a shortcut sheet, so every sheet words the shared keys the same way
    function rowUpDown(what: string): var {
        return {
            "k": ["↑", "↓"],
            "d": what + " (also J, K)"
        };
    }

    function rowLeftRight(what: string): var {
        return {
            "k": ["←", "→"],
            "d": what + " (also H, L)"
        };
    }
}

// The music surface's shortcut sheet: two columns of keys, drawn by ShortcutSheet. It has to
// fit over the five rows of the list, so each column holds nine rows at most.
import QtQuick
import qs.core

Row {
    spacing: Tokens.spaceXl

    ShortcutSheet {
        width: 250
        spacing: Tokens.spaceXs
        shortcuts: [
            Nav.rowUpDown("Move"),
            {
                "k": ["←", "→"],
                "d": "Change list (search empty)"
            },
            {
                "k": ["Ctrl", "1–3"],
                "d": "Albums, tracks, queue"
            },
            {
                "k": ["↵"],
                "d": "Play, or jump to it"
            },
            {
                "k": ["Shift", "↵"],
                "d": "Add to the queue"
            },
            {
                "k": ["Alt", "↵"],
                "d": "Play next"
            },
            {
                "k": ["Space"],
                "d": "Play or pause (search empty)"
            },
            {
                "k": ["Alt", "←→"],
                "d": "Previous, next song"
            },
            {
                "k": ["Shift", "←→"],
                "d": "Back, forward 10 seconds"
            }
        ]
    }

    ShortcutSheet {
        width: 250
        spacing: Tokens.spaceXs
        shortcuts: [
            {
                "k": ["Shift", "↑↓"],
                "d": "Volume"
            },
            {
                "k": ["Ctrl", "M"],
                "d": "Mute"
            },
            {
                "k": ["Ctrl", "S"],
                "d": "Shuffle"
            },
            {
                "k": ["Ctrl", "R"],
                "d": "Repeat: off, all, one"
            },
            {
                "k": ["Ctrl", "E"],
                "d": "Sleep: off, 15, 30, 60 min"
            },
            {
                "k": ["Ctrl", "J"],
                "d": "Go to the song that plays"
            },
            {
                "k": ["Del"],
                "d": "Remove (Ctrl+Z puts it back)"
            },
            {
                "k": ["Alt", "↑↓"],
                "d": "Move in the queue"
            },
            {
                "k": ["Esc"],
                "d": "Clear the search, then close"
            }
        ]
    }
}

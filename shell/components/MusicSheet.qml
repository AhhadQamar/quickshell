// The music surface's shortcut sheet: two columns of keys, drawn by ShortcutSheet. It has to
// fit over the six rows of the list, so each column holds twelve rows at most.
import QtQuick
import qs.core

Row {
    spacing: Tokens.spaceXl

    ShortcutSheet {
        width: 250
        spacing: 2
        shortcuts: [
{
                "k": ["↑", "↓"],
                "d": "Move, or open library"
            },
            {
                "k": ["←", "→"],
                "d": "Change list"
            },
            {
                "k": ["Ctrl", "1–5"],
                "d": "Albums … Playlists"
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
                "k": ["Ctrl", "↵"],
                "d": "Open album, playlist"
            },
            {
                "k": ["Esc"],
                "d": "Back, player, close"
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
            },
            {
                "k": ["Alt", "↑↓"],
                "d": "Move in the queue"
            },
            {
                "k": ["Ctrl", "Y"],
                "d": "Lyrics (Ctrl+↑↓ move the timing)"
            }
        ]
    }

    ShortcutSheet {
        width: 250
        spacing: 2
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
                "k": ["Ctrl", "L"],
                "d": "Like (♥ Liked Songs)"
            },
            {
                "k": ["Ctrl", "A"],
                "d": "Add to a playlist"
            },
            {
                "k": ["Ctrl", "D"],
                "d": "Download (+Shift: whole album)"
            },
            {
                "k": ["Ctrl", "T"],
                "d": "Online: Songs, Albums, …"
            },
            {
                "k": ["Del"],
                "d": "Remove (Ctrl+Z undoes)"
            },
            {
                "k": ["Ctrl", "Space"],
                "d": "Play or pause, always"
            }
        ]
    }
}

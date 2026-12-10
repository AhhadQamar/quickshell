pragma Singleton
import QtQuick
import Quickshell

// The keys of the downloads panel, as the "?" sheet lists them: groups, each with its keys
// and what they do (kept short: the sheet has two columns).

Singleton {
    readonly property var groups: [
        {
            "title": "Choose",
            "items": [
                {
                    "k": ["↑", "↓"],
                    "d": "Choose a download"
                },
                {
                    "k": ["←", "→"],
                    "d": "Switch tab"
                },
                {
                    "k": ["Ctrl", "Space"],
                    "d": "Tick one (keys then act on all ticked)"
                },
                {
                    "k": ["Ctrl", "A"],
                    "d": "Tick all shown"
                },
                {
                    "k": ["Ctrl", "I"],
                    "d": "Show or hide its details"
                },
                {
                    "k": ["Esc"],
                    "d": "Clear the search, then close"
                }
            ]
        },
        {
            "title": "Act on it",
            "items": [
                {
                    "k": ["Enter"],
                    "d": "Open, retry, pause or resume"
                },
                {
                    "k": ["Ctrl", "P"],
                    "d": "Pause or resume"
                },
                {
                    "k": ["Ctrl", "R"],
                    "d": "Retry a failed one"
                },
                {
                    "k": ["Ctrl", "E"],
                    "d": "New link for a failed one"
                },
                {
                    "k": ["Ctrl", "O"],
                    "d": "Show in the file manager"
                },
                {
                    "k": ["Ctrl", "Y"],
                    "d": "Copy its link"
                },
                {
                    "k": ["Ctrl", "T"],
                    "d": "Choose the files of a torrent"
                },
                {
                    "k": ["Ctrl", "↑", "↓"],
                    "d": "Move in the queue (Shift: to the top)"
                },
                {
                    "k": ["Del"],
                    "d": "Cancel or remove"
                }
            ]
        },
        {
            "title": "Add",
            "items": [
                {
                    "k": ["Ctrl", "N"],
                    "d": "Write a link in the add field"
                },
                {
                    "k": ["Ctrl", "G"],
                    "d": "Grab the video behind a link"
                },
                {
                    "k": ["Ctrl", "Q"],
                    "d": "Video quality for new grabs"
                }
            ]
        },
        {
            "title": "Everything at once",
            "items": [
                {
                    "k": ["Ctrl", "Shift", "P"],
                    "d": "Pause or resume all"
                },
                {
                    "k": ["Ctrl", "Shift", "R"],
                    "d": "Retry every failed one"
                },
                {
                    "k": ["Ctrl", "D"],
                    "d": "Clear the finished ones"
                },
                {
                    "k": ["Ctrl", "X"],
                    "d": "Clean up leftovers"
                }
            ]
        },
        {
            "title": "Limits and schedule",
            "items": [
                {
                    "k": ["Ctrl", "M"],
                    "d": "Speed limit for this one"
                },
                {
                    "k": ["Ctrl", "L"],
                    "d": "Download limit (Shift: upload)"
                },
                {
                    "k": ["Ctrl", "+", "-"],
                    "d": "How many at once"
                },
                {
                    "k": ["Ctrl", "S"],
                    "d": "Schedule on or off"
                },
                {
                    "k": ["Ctrl", "W"],
                    "d": "When finished: nothing, sleep, shut down"
                }
            ]
        }
    ]
}

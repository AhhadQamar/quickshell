pragma Singleton
import QtQuick
import Quickshell

// The keys of the downloads panel, as the "?" sheet lists them: groups, each with its keys
// and what they do (kept short: the sheet has two columns). They work while the list has the
// keyboard, as in the old panel; A and / go to the fields, and Enter or Esc come back.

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
                    "k": ["S"],
                    "d": "Tick one (keys then act on all ticked)"
                },
                {
                    "k": ["Ctrl", "A"],
                    "d": "Tick all shown"
                },
                {
                    "k": ["Enter"],
                    "d": "Show or hide its details"
                },
                {
                    "k": ["/"],
                    "d": "Search"
                },
                {
                    "k": ["Esc"],
                    "d": "Back out: untick, clear, close"
                }
            ]
        },
        {
            "title": "Act on it",
            "items": [
                {
                    "k": ["Space"],
                    "d": "Pause or resume"
                },
                {
                    "k": ["R"],
                    "d": "Retry a failed one"
                },
                {
                    "k": ["E"],
                    "d": "New link for a failed one"
                },
                {
                    "k": ["O"],
                    "d": "Open the file"
                },
                {
                    "k": ["F"],
                    "d": "Show in the file manager"
                },
                {
                    "k": ["Y"],
                    "d": "Copy its link"
                },
                {
                    "k": ["P"],
                    "d": "Choose the files of a torrent"
                },
                {
                    "k": ["U", "D"],
                    "d": "Move in the queue (Shift T: to the top)"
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
                    "k": ["A"],
                    "d": "Write a link in the add field (Tab: change the Save to folder)"
                },
                {
                    "k": ["V"],
                    "d": "Add the copied link"
                },
                {
                    "k": ["G"],
                    "d": "Grab the video behind the copied link"
                },
                {
                    "k": ["Q"],
                    "d": "Video quality for new grabs"
                }
            ]
        },
        {
            "title": "Everything at once",
            "items": [
                {
                    "k": ["Shift", "P"],
                    "d": "Pause or resume all"
                },
                {
                    "k": ["Shift", "R"],
                    "d": "Retry every failed one"
                },
                {
                    "k": ["C"],
                    "d": "Clear the finished ones"
                },
                {
                    "k": ["X"],
                    "d": "Clean up leftovers"
                },
                {
                    "k": ["Shift", "S"],
                    "d": "Sort by name, size or progress"
                }
            ]
        },
        {
            "title": "Limits and schedule",
            "items": [
                {
                    "k": ["M"],
                    "d": "Speed limit for this one"
                },
                {
                    "k": ["Shift", "L"],
                    "d": "Download speed limit"
                },
                {
                    "k": ["+", "-"],
                    "d": "How many at once"
                },
                {
                    "k": ["Z"],
                    "d": "Schedule on or off"
                },
                {
                    "k": ["W"],
                    "d": "When finished: nothing, sleep, shut down"
                }
            ]
        }
    ]
}

pragma Singleton
import QtQuick
import Quickshell

// The keys of the downloads panel, as the "?" sheet lists them.

Singleton {
    readonly property var list: [
        {
            "k": ["↑", "↓"],
            "d": "Choose a download"
        },
        {
            "k": ["Enter"],
            "d": "Add a pasted link, or open (finished) or pause and resume"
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
            "k": ["Ctrl", "O"],
            "d": "Show in the file manager"
        },
        {
            "k": ["Del"],
            "d": "Cancel or remove"
        },
        {
            "k": ["Ctrl", "D"],
            "d": "Clear the finished ones"
        },
        {
            "k": ["Ctrl", "Shift", "R"],
            "d": "Retry every failed one"
        },
        {
            "k": ["←", "→"],
            "d": "Switch between All, Active, Waiting, Failed and Done"
        },
        {
            "k": ["Ctrl", "Space"],
            "d": "Tick a download (Pause, Retry and Delete then act on all ticked)"
        },
        {
            "k": ["Ctrl", ","],
            "d": "Show or hide the limits, schedule and clean-up row"
        },
        {
            "k": ["Ctrl", "A"],
            "d": "Tick all shown"
        },
        {
            "k": ["Ctrl", "I"],
            "d": "Details of the chosen download"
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
            "d": "Move a waiting download in the queue (add Shift: to the top)"
        },
        {
            "k": ["Ctrl", "M"],
            "d": "Speed limit for this download"
        },
        {
            "k": ["Ctrl", "L"],
            "d": "Download speed limit (Shift: upload)"
        },
        {
            "k": ["Ctrl", "+", "-"],
            "d": "How many downloads at once"
        },
        {
            "k": ["Ctrl", "S"],
            "d": "Schedule on or off"
        },
        {
            "k": ["Ctrl", "W"],
            "d": "When finished: nothing, sleep, shut down"
        },
        {
            "k": ["Ctrl", "X"],
            "d": "Clean up leftovers of failed downloads"
        },
        {
            "k": ["Ctrl", "Shift", "P"],
            "d": "Pause or resume everything"
        },
        {
            "k": ["Ctrl", "G"],
            "d": "Grab the video behind the typed or copied link"
        },
        {
            "k": ["Ctrl", "Q"],
            "d": "Video quality for new grabs"
        },
        {
            "k": ["Ctrl", "E"],
            "d": "Give a failed one a new link (paste it, then Enter)"
        },
        {
            "k": ["Esc"],
            "d": "Clear the search, then close"
        }
    ]
}

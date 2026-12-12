pragma Singleton
import QtQuick
import Quickshell

// The keys of the screen time panel, as the "?" sheet lists them (the same sheet as the
// downloads panel: groups, each with its keys and what they do).

Singleton {
    readonly property var groups: [
        {
            "title": "Move",
            "items": [
                {
                    "k": ["←", "→"],
                    "d": "Earlier or later period"
                },
                {
                    "k": ["↑", "↓"],
                    "d": "Choose an app"
                },
                {
                    "k": ["T"],
                    "d": "Back to today"
                }
            ]
        },
        {
            "title": "Look",
            "items": [
                {
                    "k": ["1", "2", "3"],
                    "d": "Day, week or month"
                },
                {
                    "k": ["Tab"],
                    "d": "Next range"
                },
                {
                    "k": ["Enter"],
                    "d": "Windows of the app"
                },
                {
                    "k": ["A"],
                    "d": "More or fewer apps"
                }
            ]
        },
        {
            "title": "Panel",
            "items": [
                {
                    "k": ["?"],
                    "d": "This sheet"
                },
                {
                    "k": ["Esc"],
                    "d": "Fold windows, then close"
                }
            ]
        }
    ]
}

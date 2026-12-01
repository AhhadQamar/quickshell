pragma Singleton
import QtQuick
import Quickshell
import qs.core

// What the power menu can do: the list, and running one. Locking goes through
// loginctl, so whatever listens for lock-session does the locking.

Singleton {
    // critical = needs a second press
    readonly property var actions: [
        {
            "label": "Lock",
            "icon": Icons.lock,
            "cmd": "loginctl lock-session",
            "critical": false
        },
        {
            "label": "Log out",
            "icon": Icons.logout,
            "cmd": "loginctl terminate-session \"$XDG_SESSION_ID\"",
            "critical": false
        },
        {
            "label": "Suspend",
            "icon": Icons.suspend,
            "cmd": "systemctl suspend",
            "critical": false
        },
        {
            "label": "Reboot",
            "icon": Icons.reboot,
            "cmd": "systemctl reboot",
            "critical": true
        },
        {
            "label": "Shut down",
            "icon": Icons.power,
            "cmd": "systemctl poweroff",
            "critical": true
        }
    ]

    function run(action): void {
        Quickshell.execDetached(["bash", "-c", action.cmd]);
    }
}

pragma Singleton
import QtQuick
import Quickshell

// User settings. Grows into the one place the Nix module writes to.
// It imports no other service, so nothing can depend on it in a circle.

Singleton {
    // Keep equal to "slots" in hypr/config/modules/monitors.lua
    readonly property int slotsPerMonitor: 10
    readonly property bool clock12h: true

    // Pomodoro and timer (services/Clocks.qml)
    readonly property int pomodoroFocusMin: 25
    readonly property int pomodoroShortMin: 5
    readonly property int pomodoroLongMin: 15
    // A long break after this many focus sessions
    readonly property int pomodoroLongEvery: 4
    // Start the next phase by itself when one ends
    readonly property bool pomodoroAutoStart: false
    // Hold notification toasts back while a focus session runs
    readonly property bool focusSilencesNotifications: true
    readonly property int timerDefaultMin: 10
    // The lengths offered as chips in the clock's timer view
    readonly property var timerPresetsMin: [1, 3, 5, 10, 15, 20, 25, 30, 45, 60, 90]
    // Played when a timer, a Pomodoro phase or an alarm ends (empty = silent)
    readonly property var clockSound: ["bash", "-c", "IFS=:; for d in $XDG_DATA_DIRS /run/current-system/sw/share; do f=\"$d/sounds/freedesktop/stereo/alarm-clock-elapsed.oga\"; [ -f \"$f\" ] && exec pw-play \"$f\"; done"]
    // false = this shell only mirrors the clock state and never rings or moves it
    // on. Use it while the old shell runs too, so one of them rings, not both.
    readonly property bool clockRings: true

    // Paths and programs
    readonly property string home: Quickshell.env("HOME")
    readonly property string terminal: "kitty"
    readonly property string fileManager: "yazi"
    // aria2 (a user service) and the file holding its RPC secret
    readonly property string aria2Url: "http://localhost:6800/jsonrpc"
    readonly property string aria2SecretFile: "/run/agenix/aria2-rpc-secret"
    // Downloads go into a folder by file type (under $HOME) unless one was chosen
    readonly property bool downloadAutoCategory: true
    readonly property var downloadCategories: [
        {
            "name": "Videos",
            "dir": "Videos",
            "exts": ["mp4", "mkv", "webm", "avi", "mov", "wmv", "flv", "m4v", "mpg", "mpeg", "ts"]
        },
        {
            "name": "Music",
            "dir": "Music",
            "exts": ["mp3", "flac", "ogg", "opus", "m4a", "aac", "wav", "wma"]
        },
        {
            "name": "Documents",
            "dir": "Documents",
            "exts": ["pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "odt", "ods", "odp", "epub", "djvu", "mobi"]
        },
        {
            "name": "Archives",
            "dir": "Downloads/Archives",
            "exts": ["zip", "rar", "7z", "tar", "gz", "xz", "bz2", "zst", "tgz", "iso", "img"]
        },
        {
            "name": "Programs",
            "dir": "Downloads/Programs",
            "exts": ["exe", "msi", "deb", "rpm", "appimage", "apk", "dmg"]
        }
    ]
    // What the Wi-Fi tab's Settings opens: the graphical editor if it is installed
    // (nm-connection-editor, from networkmanagerapplet), otherwise nmtui in the terminal
    // (it comes with NetworkManager itself). Replace the whole list to use something else.
    readonly property var networkEditor: ["sh", "-c", "command -v nm-connection-editor >/dev/null 2>&1 && exec nm-connection-editor; exec " + terminal + " -e nmtui"]
    readonly property string musicDir: home + "/Music"
    // Online music search: results asked for at a time, and the most it will ask for
    readonly property int musicSearchPage: 30
    readonly property int musicSearchMax: 200
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (home + "/.local/state")) + "/quickshell"
    readonly property string wallpaperDir: home + "/Pictures/Wallpapers"
    readonly property string screenshotDir: home + "/Pictures/Screenshots"
    // Package search (services/Pkgs.qml): your flake, the same variable `nh` uses, and the
    // file `Add to home.nix` edits
    readonly property string flakeDir: {
        const e = Quickshell.env("SYS_FLAKE") || Quickshell.env("NH_FLAKE");
        return e && e.length > 0 ? e : home + "/nixos";
    }
    readonly property string homeFile: flakeDir + "/hosts/licht/home.nix"
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")) + "/quickshell"
}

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
    // on. Use it when a second instance runs too, so one of them rings, not both.
    readonly property bool clockRings: true

    // Paths and programs
    readonly property string home: Quickshell.env("HOME")
    readonly property string terminal: "kitty"
    // Runs a Python helper with qs-music-py when it exists, else with python3
    readonly property string pyLauncher: "p=$(command -v qs-music-py || command -v python3) || { echo '{\"ok\":false,\"error\":\"no python found\"}'; exit 0; }; exec \"$p\" \"$@\""
    readonly property string fileManager: "yazi"
    // aria2 (a user service) and the file holding its RPC secret
    readonly property string aria2Url: "http://localhost:6800/jsonrpc"
    readonly property string aria2SecretFile: "/run/agenix/aria2-rpc-secret"
    // Downloads go into a folder by file type (under $HOME) unless one was chosen
    readonly property bool downloadAutoCategory: true
    // Add links to the downloads as soon as you copy them, if they are files
    // (an archive, a video, a torrent, a magnet link...). Off, because copying a
    // link to send to someone then starts a download.
    readonly property bool downloadClipboardAdd: false
    // Torrents and magnet links are added paused, and a list of their files opens for you to tick
    // the ones you want (Ctrl+T opens it again on any torrent). A torrent with a single file just
    // starts.
    readonly property bool downloadTorrentPick: true
    // The scheduler (Ctrl+S in the panel, or `qs ipc call downloads schedule on`): downloads run
    // inside this window and wait outside it. A window that ends before it starts runs over
    // midnight.
    readonly property var downloadSchedule: ({
            "start": "02:00",
            "stop": "07:00"
        })
    // Ctrl+X sweeps up what failed downloads left behind: orphaned .aria2 files and their
    // half-written data (in the downloads folder and the type folders above), and yt-dlp's
    // day-old partial files in these folders (relative to $HOME)
    readonly property var downloadCleanupVideoDirs: ["Videos"]
    // The monthly data counter always runs: it is the "this month" figure in the panel. Give it a
    // limit in GB (0 = none) and you are told at 80% and at 100%. With downloadPauseAtCap on,
    // everything also pauses at 100%, and carries on when the next month starts.
    readonly property real downloadMonthlyCapGB: 0
    readonly property bool downloadPauseAtCap: false
    // A link added with the panel open is looked at first (downloads/preview.py): its
    // name, size, where it would go and the room there, and whether it can be
    // resumed. "ask" shows that and waits for Enter; "note" shows it as a note and
    // starts at once; "off" adds without looking. (Adds from the bar and `qs ipc`
    // are never held up.)
    readonly property string downloadPreview: "ask"
    // Links to these sites are video pages: they go to yt-dlp, not aria2
    // Q in the panel steps through these. Default: whatever ~/.config/yt-dlp says.
    readonly property var downloadVideoQualities: [
        {
            "label": "Default",
            "args": []
        },
        {
            "label": "Best",
            "args": ["-f", "bv*+ba/b"]
        },
        {
            "label": "1080p",
            "args": ["-f", "bv*[height<=1080]+ba/b[height<=1080]"]
        },
        {
            "label": "720p",
            "args": ["-f", "bv*[height<=720]+ba/b[height<=720]"]
        },
        {
            "label": "480p",
            "args": ["-f", "bv*[height<=480]+ba/b[height<=480]"]
        },
        {
            "label": "Audio",
            "audio": true,
            "args": ["-f", "ba[ext=m4a]/ba/b", "-x", "--audio-format", "m4a"]
        }
    ]
    // How many videos are fetched at once
    readonly property int downloadVideoParallel: 2
    // A browser to take your logins from, for sites that want you signed in (age-restricted or
    // members-only videos), e.g. "firefox". Empty: none.
    readonly property string downloadVideoCookies: ""
    readonly property var downloadVideoSites: ["youtube.com", "youtu.be", "vimeo.com", "twitch.tv", "dailymotion.com", "twitter.com", "x.com", "reddit.com", "tiktok.com", "facebook.com", "instagram.com", "bilibili.com", "rumble.com", "streamable.com", "odysee.com", "soundcloud.com", "bandcamp.com", "nicovideo.jp", "vk.com", "ok.ru"]
    // "Save to" choices in the downloads panel, relative to $HOME. The first one (empty dir)
    // means the folder by file type, or aria2's own default.
    readonly property var downloadFolders: [
        {
            "label": "",
            "dir": ""
        },
        {
            "label": "Videos",
            "dir": "Videos"
        },
        {
            "label": "Music",
            "dir": "Music"
        },
        {
            "label": "Documents",
            "dir": "Documents"
        }
    ]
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
    // Obsidian vault used by the Inbox tool
    readonly property string vaultDir: home + "/Documents/Vault"
    // ---- Music lyrics ---------------------------------------------------------
    // Lyrics come from LRCLIB (free, no account). With this on, lyrics found for
    // a file in your library are saved next to it as Song.lrc, so any player, and
    // this one offline, can use them.
    readonly property bool musicLyricsSave: true
    // The bar's music chip shows the line being sung, in place of the title and
    // artist (they come back in the gaps, and when a song has no synced lyrics).
    // Lyrics are then looked up for every song that plays, not only while the
    // panel shows them.
    readonly property bool musicBarLyrics: true

    readonly property string screenshotDir: home + "/Pictures/Screenshots"
    // Package search (services/Pkgs.qml): your flake, the same variable `nh` uses, and the
    // file `Add to home.nix` edits
    readonly property string flakeDir: {
        const e = Quickshell.env("SYS_FLAKE") || Quickshell.env("NH_FLAKE");
        return e && e.length > 0 ? e : home + "/nixos";
    }
    readonly property string homeFile: flakeDir + "/hosts/licht/home.nix"
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")) + "/quickshell"

    // System updater (services/Updater): the nixosConfigurations entry until `hostname` answers,
    // whether a good switch commits flake.lock (that file only, never pushed), how often the
    // schedule checks, the battery level below which it does not, and how old a generation is
    // before "remove older" takes it
    readonly property string flakeHost: "licht"
    readonly property bool commitLock: true
    readonly property int updateCheckHours: 6
    readonly property int minBatteryForCheck: 30
    readonly property int generationKeepDays: 14

    // Screen time: the daily goal in minutes. 0 hides every goal marker.
    readonly property int dailyGoalMinutes: 360
}

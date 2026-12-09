pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the downloads remember between runs, in ~/.local/state/quickshell/downloads.json: the
// schedule, the video quality, the month's count and the video grabs that were not finished
// (they come back paused). What to do when finished is not saved: a forgotten "shut down" would
// be a nasty surprise.

Singleton {
    id: st

    // False until the file has been read (or found missing): saving before that would lose it
    property bool ready: false

    // Asks for a save soon: settings are written now and then, not at every byte
    function later(): void {
        if (!timer.running)
            timer.start();
    }

    function save(): void {
        if (!ready)
            return;
        file.setText(JSON.stringify({
            "schedOn": DownloadSchedule.schedOn,
            "holding": DownloadSchedule.holding,
            "quality": DownloadGrabs.quality,
            "usage": DownloadUsage.usage,
            "grabs": DownloadGrabs.grabs.filter(j => j.state !== "done").map(j => ({
                        "url": j.url,
                        "title": j.title,
                        "quality": j.quality,
                        "args": j.args,
                        "audioOnly": j.audioOnly,
                        "playlist": j.playlist,
                        "state": j.state === "failed" ? "failed" : "paused",
                        "error": j.error
                    }))
        }));
    }

    // Called once from Downloads.start so the file is read from the start
    function start(): void {
        Quickshell.execDetached(["mkdir", "-p", Config.stateDir]);
        file.reload();
    }

    FileView {
        id: file

        path: Config.stateDir + "/downloads.json"
        printErrors: false
        onLoadFailed: st.ready = true
        onLoaded: {
            st.ready = true;
            try {
                const d = JSON.parse(text());
                if (d.schedOn === true) {
                    DownloadSchedule.schedOn = true;
                    DownloadSchedule.windowLast = null;
                }
                DownloadSchedule.holding = d.holding === true;
                if (typeof d.quality === "number" && d.quality >= 0 && d.quality < Config.downloadVideoQualities.length)
                    DownloadGrabs.quality = d.quality;
                if (d.usage && typeof d.usage.month === "string")
                    DownloadUsage.usage = Object.assign({}, DownloadUsage.usage, d.usage);
                if (Array.isArray(d.grabs) && DownloadGrabs.grabs.length === 0)
                    DownloadGrabs.grabs = d.grabs.filter(g => typeof g.url === "string").map(g => DownloadGrabs.make(g));
            } catch (e) {}
        }
    }

    // Grabs come and go: keep the file in step
    Connections {
        target: DownloadGrabs

        function onGrabsChanged(): void {
            st.later();
        }
    }

    Timer {
        id: timer

        interval: 15000
        onTriggered: st.save()
    }
}

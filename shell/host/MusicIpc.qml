// The "music" target: the usual toggle, open, close, plus what the binds and scripts use.
// `media` is for the media keys: it drives this player while it has a song, and otherwise
// leaves the key to whatever else is playing (a browser, VLC) through playerctl.
import Quickshell
import Quickshell.Io
import qs.services

IpcHandler {
    target: "music"

    function toggle(): void {
        SurfaceState.toggle("music");
    }

    function open(): void {
        SurfaceState.open("music");
    }

    function close(): void {
        if (SurfaceState.current === "music")
            SurfaceState.close();
    }

    function playpause(): void {
        Music.playPause();
    }

    function next(): void {
        Music.next();
    }

    function prev(): void {
        Music.prev();
    }

    function stop(): void {
        Music.stop();
    }

    // Re-read ~/Music
    function rescan(): void {
        MusicLibrary.scan();
    }

    // Pick up the last queue and position
    function resume(): void {
        MusicQueue.resume();
    }

    // Show or hide the lyrics of the song that plays (opens the panel on them when it is closed)
    function lyrics(): void {
        if (SurfaceState.current === "music") {
            MusicLyrics.viewing = !MusicLyrics.viewing && Music.hasTrack;
        } else if (Music.hasTrack) {
            MusicLyrics.viewing = true;
            SurfaceState.open("music");
        }
    }

    // Heart or un-heart the song that plays
    function like(): void {
        const e = MusicLists.playingEntry();
        if (e !== null)
            MusicLists.toggleLike(e);
    }

    // Download the song that plays, when it is a stream
    function download(): void {
        const e = MusicLists.playingEntry();
        if (e !== null && Music.isRemote(e.path) && !MusicDownloads.downloaded(e.path))
            MusicDownloads.download(e.path, "track", e.title);
    }

    // Shuffle everything in the library
    function shuffleall(): void {
        const all = MusicLibrary.tracks.slice();
        for (let i = all.length - 1; i > 0; i--) {
            const j = Math.floor(Math.random() * (i + 1));
            [all[i], all[j]] = [all[j], all[i]];
        }
        MusicQueue.playEntries(all, 0);
    }

    // Pause after this many minutes, fading out (0 = off)
    function sleep(minutes: int): void {
        MusicSleep.set(minutes);
    }

    function media(action: string): void {
        if (!Music.hasTrack) {
            Quickshell.execDetached(["playerctl", action === "playpause" ? "play-pause" : (action === "prev" ? "previous" : action)]);
        } else if (action === "playpause") {
            Music.playPause();
        } else if (action === "next") {
            Music.next();
        } else if (action === "prev") {
            Music.prev();
        }
    }
}

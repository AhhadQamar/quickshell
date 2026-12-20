pragma Singleton
import QtQuick
import Quickshell

// What the clipboard panel does with an entry: copy it (as stored, with its own type),
// paste it into the window you came from, join several, or run one of its actions (open it,
// clean a link, change a colour's notation ...), and pin or unpin one. The history and the pins are
// ClipboardState's; what the text changes are is ClipText's. Each one that finishes closes
// the panel.
Singleton {
    id: root

    // A moment for the window you came from to take the keys back, then paste; terminals
    // paste with ctrl+shift+v
    readonly property string pasteTail: "sleep 0.25; if ! command -v wtype >/dev/null 2>&1; then notify-send -a Clipboard 'Cannot paste' 'wtype is not installed'; exit 0; fi; case \"$(printf %s \"$CLS\" | tr A-Z a-z)\" in kitty|foot|footclient|alacritty|ghostty|com.mitchellh.ghostty|org.wezfurlong.wezterm|wezterm|konsole|xterm|st|st-256color) wtype -M ctrl -M shift -k v -m shift -m ctrl;; *) wtype -M ctrl -k v -m ctrl;; esac"


    // ---- Copying ------------------------------------------------------------
    // The thing as it is stored, with its own type; `paste` also pastes it into the window
    // you came from
    function copyEntry(e, paste: bool): void {
        if (!e)
            return;
        if (e.pid !== "") {
            copyText(e.text, paste);
            return;
        }
        const script = "id=$1; mime=$2; paste=$3; CLS=$4; if [ -n \"$mime\" ]; then cliphist decode \"$id\" | wl-copy --type \"$mime\"; else cliphist decode \"$id\" | wl-copy; fi; [ \"$paste\" = 1 ] || exit 0; " + pasteTail;
        Quickshell.execDetached(["bash", "-c", script, "_", e.id, ClipText.mimeOf(e), paste ? "1" : "0", ClipboardState.prevApp]);
        SurfaceState.close();
    }

    function copyText(text: string, paste: bool): void {
        const script = "printf '%s' \"$1\" | wl-copy; [ \"$2\" = 1 ] || exit 0; CLS=$3; " + pasteTail;
        Quickshell.execDetached(["bash", "-c", script, "_", text, paste ? "1" : "0", ClipboardState.prevApp]);
        SurfaceState.close();
    }

    // Several entries as one, oldest first, one per line
    function copyMany(list): void {
        const items = list.filter(e => !e.binary).slice().reverse().map(e => e.pid !== "" ? "p:" + e.text : "h:" + e.id);
        if (items.length === 0) {
            ClipboardState.say("Only text can be joined", true);
            return;
        }
        const script = "{ first=1; for a in \"$@\"; do [ $first = 1 ] || printf '\\n'; first=0; case \"$a\" in h:*) cliphist decode \"${a#h:}\";; p:*) printf '%s' \"${a#p:}\";; esac; done; } | wl-copy";
        Quickshell.execDetached(["bash", "-c", script, "_"].concat(items));
        SurfaceState.close();
    }

    // ---- Actions ------------------------------------------------------------
    function runAction(id: string, e): void {
        if (!e)
            return;
        const text = e.pid !== "" ? e.text : (ClipboardState.textOf(e) !== "" ? ClipboardState.textOf(e) : e.preview);
        if (id === "open" && e.kind === "image") {
            Quickshell.execDetached(["bash", "-c", "umask 077; mkdir -p \"$1\"; f=\"$1/open-$2.$3\"; cliphist decode \"$2\" > \"$f\" && xdg-open \"$f\"", "_", ClipboardState.thumbDir, e.id, ClipText.extOf(e)]);
        } else if (id === "open") {
            Quickshell.execDetached(["xdg-open", e.kind === "path" ? ClipText.expandPath(text, Config.home) : text.trim()]);
        } else if (id === "folder") {
            const p = ClipText.expandPath(text, Config.home);
            Quickshell.execDetached(["xdg-open", p.replace(/\/[^\/]*$/, "") || "/"]);
        } else if (id === "save") {
            Quickshell.execDetached(["bash", "-c", "d=\"$HOME/Pictures/Clipboard\"; mkdir -p \"$d\" && cliphist decode \"$1\" > \"$d/clip-$1.$2\" && notify-send -a Clipboard -i image-x-generic 'Image saved' \"$d/clip-$1.$2\"", "_", e.id, ClipText.extOf(e)]);
            ClipboardState.say("Saving to ~/Pictures/Clipboard", false);
            return;
        } else {
            const out = ClipText.transform(id, text);
            if (out === null)
                return;
            copyText(out, false);
            return;
        }
        SurfaceState.close();
    }

    // ---- Pins ---------------------------------------------------------------
    function togglePin(e): void {
        if (!e)
            return;
        const mine = ClipboardState.pinsOf(e);
        if (mine.length > 0) {
            ClipboardState.pins = ClipboardState.pins.filter(p => mine.indexOf(p.pid) < 0);
            ClipboardState.commitPins();
            ClipboardState.say("Unpinned", false);
            return;
        }
        if (e.binary) {
            ClipboardState.say("Only text can be pinned", true);
            return;
        }
        const text = ClipboardState.textOf(e);
        if (text === "") {
            // Not read yet: read it, and pin as soon as it is there
            pinWait.target = e.id;
            ClipboardState.ensureText(e);
            pinWait.restart();
            return;
        }
        if (unescape(encodeURIComponent(text)).length >= ClipboardState.textBytes) {
            ClipboardState.say("Too long to pin whole", true);
            return;
        }
        ClipboardState.pins = [
            {
                "pid": Date.now().toString(36) + Math.floor(Math.random() * 1296).toString(36),
                "text": text,
                "at": Math.floor(Date.now() / 1000),
                "src": e.id
            }
        ].concat(ClipboardState.pins);
        ClipboardState.commitPins();
        ClipboardState.say("Pinned", false);
    }

    // qs ipc call clipboard pin: the newest entry
    function pinNewest(): string {
        if (ClipboardState.entries.length === 0)
            return "error: history is empty";
        const e = ClipboardState.entries[0];
        if (e.binary)
            return "error: only text can be pinned";
        if (ClipboardState.isPinned(e))
            return "ok: already pinned";
        // The text has to be read first
        pinWait.target = e.id;
        ClipboardState.ensureText(e);
        pinWait.restart();
        return "ok";
    }

    // "Pin the newest" waits for its text to load
    Timer {
        id: pinWait

        property string target: ""
        property int ticks: 0

        interval: 150
        repeat: true
        onRunningChanged: {
            if (running)
                ticks = 0;
        }
        onTriggered: {
            ticks++;
            const e = ClipboardState.entries.find(x => x.id === target);
            if (e && ClipboardState.textOf(e) !== "") {
                stop();
                root.togglePin(e);
            } else if (ticks > 20) {
                stop();
                ClipboardState.say("Could not read the entry to pin it", true);
            }
        }
    }
}

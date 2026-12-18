pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Quick capture into the Obsidian vault (LifeOS layout): no UI in here. A capture is a Note (a new note in
// 00 Inbox, titled by its first line), a Daily line ("- 14:32 text" added to today's daily note) or a Task
// ("- [ ] text" added to 00 Inbox/Inbox.md, or to today's daily note if taskFile is empty). It holds what is
// typed (`draft`, kept when the panel closes), works out where a capture will land and what it will say,
// writes it with `sh`, and lists the notes in the Inbox folder. If a capture needs today's daily note and it
// doesn't exist yet, the note is first created from the vault's Daily template so its properties are intact.
// The panel is surfaces/inbox; its IPC door is host/InboxIpc.

Singleton {
    id: root

    // ---- Settings -------------------------------------------------------
    // Your vault (Config.vaultDir). Folders and files below are relative to it.
    readonly property string vaultDir: Config.vaultDir
    readonly property string inboxFolder: "00 Inbox"
    // "" if daily notes live in the vault root
    readonly property string dailyFolder: "10 Journal/Daily"
    // Must match Obsidian's daily note format
    readonly property string dailyFormat: "yyyy-MM-dd"
    // Template used when a capture has to create today's daily note
    readonly property string dailyTemplate: "90 System/Templates/Daily.md"
    // Must match the title line in the template: {{date:dddd, D MMMM YYYY}}
    readonly property string dailyHeading: "dddd, d MMMM yyyy"
    // Tasks go here, e.g. "Tasks.md". Leave empty to put them in today's daily note.
    readonly property string taskFile: "00 Inbox/Inbox.md"
    // Notes in the Inbox folder that are not captures, so the recent list skips them
    readonly property var inboxIgnore: ["Inbox.md", "Later.md"]
    // Give new notes a `created:` (and `tags:`) property header
    readonly property bool addFrontmatter: true
    readonly property bool notifyOnSave: true
    readonly property int recentCount: 4

    readonly property var modes: [
        {
            "id": "note",
            "label": "Note",
            "placeholder": "Capture a thought…"
        },
        {
            "id": "daily",
            "label": "Daily",
            "placeholder": "Add to today's daily note…"
        },
        {
            "id": "task",
            "label": "Task",
            "placeholder": "Add a task…"
        }
    ]
    // Runs as: sh -c <script> sh <text> <file> <append|create> <stamp> <template> <heading>
    // The text and paths are arguments, never pasted into the script, so
    // quotes or $ in a note can't break it. If appending to a file that
    // doesn't exist yet and a template is given, the file is first made from
    // the template (its {{date...}} placeholder replaced by <heading>).
    // Prints the file it wrote.
    readonly property var writeLines: ['mkdir -p "$(dirname "$2")" || exit 1', 'f="$2"', 'if [ "$3" = append ]; then', '  if [ ! -e "$f" ] && [ -n "$5" ] && [ -f "$5" ]; then', '    sed "s/{{date[^}]*}}/$6/g" "$5" > "$f" || exit 1', '  fi', '  if [ -s "$f" ] && [ -n "$(tail -c1 "$f")" ]; then printf "\\n" >> "$f"; fi', '  printf "%s\\n" "$1" >> "$f"', 'else', '  if [ -e "$f" ]; then f="${2%.md} $4.md"; fi', '  set -C', '  printf "%s\\n" "$1" > "$f" || exit 1', 'fi', 'printf "%s" "$f"']

    // ---- State ----------------------------------------------------------
    property int mode: 0
    // What is typed. Kept while the panel is closed.
    property string draft: ""
    property bool openAfter: false
    property int lastMode: 0
    property string pendingText: ""
    // Notes in the Inbox folder, newest first: { name, t } (t = modified, epoch seconds)
    property var inboxNotes: []
    // The recent note picked with the keyboard (-1 = none)
    property int recentIndex: -1
    // Kept fresh while the panel is open, so "5 min" stays true
    property real nowSec: Date.now() / 1000
    readonly property bool busy: writer.running

    readonly property var current: modes[mode]
    readonly property string vaultName: vaultDir.split("/").pop()
    readonly property string destLabel: {
        const t = draft.trim();
        if (mode === 0 && t === "")
            return inboxFolder + "/";
        return destinationOf(mode, t);
    }
    // The folder and the file name, so they can be drawn differently
    readonly property string destDir: destLabel.indexOf("/") >= 0 ? destLabel.slice(0, destLabel.lastIndexOf("/") + 1) : ""
    readonly property string destName: destLabel.slice(destDir.length)
    readonly property var tags: tagsIn(draft)
    readonly property var recents: inboxNotes.slice(0, recentCount)
    readonly property bool canSave: draft.trim() !== "" && !busy

    // ---- Text helpers ---------------------------------------------------
    // Note title: first non-empty line, minus #tags and anything Obsidian refuses in a file name
    function slugFor(text: string): string {
        const lines = text.split("\n");
        let first = "";
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].replace(/(^|\s)#[A-Za-z0-9_\/-]+/g, " ").replace(/[\\\/:*?"<>|#^\[\]]/g, "").replace(/\s+/g, " ").replace(/^[.\s]+|[.\s]+$/g, "");
            if (line !== "") {
                first = line;
                break;
            }
        }
        return first.slice(0, 60).replace(/[.\s]+$/g, "") || "Capture";
    }

    function tagsIn(text: string): var {
        const found = [];
        const re = /(?:^|\s)#([A-Za-z0-9_\/-]+)/g;
        let m;
        while ((m = re.exec(text)) !== null) {
            // Obsidian doesn't treat all-digit words like #1 as tags
            if (/\D/.test(m[1]) && found.indexOf(m[1]) === -1)
                found.push(m[1]);
        }
        return found;
    }

    function indentRest(text: string, pad: string): string {
        return text.split("\n").map((l, i) => {
            return i === 0 ? l : pad + l;
        }).join("\n");
    }

    // True when a capture in mode `m` is written to today's daily note
    function usesDaily(m: int): bool {
        return m === 1 || (m === 2 && taskFile === "");
    }

    // Vault-relative path a capture in mode `m` will be written to
    function destinationOf(m: int, text: string): string {
        const day = Qt.formatDateTime(new Date(), dailyFormat) + ".md";
        const daily = dailyFolder !== "" ? dailyFolder + "/" + day : day;
        if (m === 1)
            return daily;
        if (m === 2)
            return taskFile !== "" ? taskFile : daily;
        return inboxFolder + "/" + slugFor(text) + ".md";
    }

    function bodyFor(m: int, text: string): string {
        const now = new Date();
        if (m === 1)
            return "- " + Qt.formatDateTime(now, "HH:mm") + " " + indentRest(text.replace(/^[-*]\s+/, ""), "  ");
        if (m === 2)
            return "- [ ] " + indentRest(text.replace(/^(?:[-*]\s+)?(?:\[[ xX]?\]\s*)?/, ""), "  ");
        if (!addFrontmatter)
            return text;
        const tags = tagsIn(text);
        let head = "---\ncreated: " + Qt.formatDateTime(now, "yyyy-MM-dd'T'HH:mm") + "\n";
        if (tags.length > 0)
            head += "tags: [" + tags.join(", ") + "]\n";
        return head + "---\n\n" + text;
    }

    // "now", "5 min", "3 h", "2 d", then a date
    function agoText(t: real): string {
        const s = Math.max(0, nowSec - t);
        if (s < 60)
            return "now";
        if (s < 3600)
            return Math.floor(s / 60) + " min";
        if (s < 86400)
            return Math.floor(s / 3600) + " h";
        if (s < 86400 * 14)
            return Math.floor(s / 86400) + " d";
        return Qt.formatDateTime(new Date(t * 1000), "d MMM");
    }

    // ---- Actions --------------------------------------------------------
    function save(m: int, text: string, andOpen: bool): bool {
        const clean = text.trim();
        if (clean === "" || writer.running)
            return false;
        lastMode = m;
        openAfter = andOpen === true;
        pendingText = clean;
        const now = new Date();
        writer.command = ["sh", "-c", writeLines.join("\n"), "sh", bodyFor(m, clean), vaultDir + "/" + destinationOf(m, clean), m === 0 ? "create" : "append", Qt.formatDateTime(now, "yyyy-MM-dd HHmmss"), usesDaily(m) ? vaultDir + "/" + dailyTemplate : "", Qt.formatDateTime(now, dailyHeading)];
        writer.running = true;
        return true;
    }

    // Saves the draft; true when it was sent (the draft is then empty)
    function submit(andOpen: bool): bool {
        if (!save(mode, draft, andOpen))
            return false;
        draft = "";
        return true;
    }

    function cycleMode(step: int): void {
        mode = (mode + step + modes.length) % modes.length;
    }

    // ctrl+n / ctrl+p walk through the recent notes; -1 is "none picked"
    function moveRecent(step: int): void {
        const n = recents.length;
        if (n > 0)
            recentIndex = Math.max(-1, Math.min(n - 1, recentIndex + step));
    }

    // Opens a vault-relative path in Obsidian through its URI scheme
    function openNote(rel: string): void {
        const uri = "obsidian://open?vault=" + encodeURIComponent(vaultName) + "&file=" + encodeURIComponent(rel.replace(/\.md$/, ""));
        Quickshell.execDetached(["obsidian", uri]);
    }

    function openRecent(i: int): bool {
        if (i < 0 || i >= recents.length)
            return false;
        openNote(inboxFolder + "/" + recents[i].name);
        return true;
    }

    // The panel opened: fresh clock, nothing picked, the folder read again
    function refresh(): void {
        nowSec = Date.now() / 1000;
        recentIndex = -1;
        lister.running = true;
    }

    function saved(path: string): void {
        const prefix = vaultDir + "/";
        const rel = path.indexOf(prefix) === 0 ? path.slice(prefix.length) : path;
        const name = rel.split("/").pop().replace(/\.md$/, "");
        const titles = ["Saved to Inbox", "Added to daily note", "Task added"];
        if (notifyOnSave)
            Quickshell.execDetached(["notify-send", "-a", "Inbox", "-i", "document-save", titles[lastMode], name]);
        if (openAfter)
            openNote(rel);
        lister.running = true;
    }

    function failed(): void {
        Quickshell.execDetached(["notify-send", "-a", "Inbox", "-u", "critical", "-i", "dialog-error", "Capture failed", "Couldn't write to " + vaultDir]);
        // Put the text back so nothing is lost
        if (draft === "")
            draft = pendingText;
    }

    Process {
        id: writer

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    root.saved(text.trim());
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    console.log("Inbox: " + text.trim());
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.failed();
        }
    }

    // Notes in the Inbox folder with when they were last changed, newest first.
    // Inbox.md and Later.md are not captures, so they are left out.
    Process {
        id: lister

        command: {
            let skip = "";
            for (let i = 0; i < root.inboxIgnore.length; i++)
                skip += ' ! -name "' + root.inboxIgnore[i] + '"';
            return ["sh", "-c", 'd="$1"; [ -d "$d" ] && find "$d" -maxdepth 1 -type f -name "*.md"' + skip + ' -printf "%T@ %f\\n" | sort -rn', "sh", root.vaultDir + "/" + root.inboxFolder];
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                const lines = text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const sp = lines[i].indexOf(" ");
                    if (sp < 1)
                        continue;
                    out.push({
                        "name": lines[i].slice(sp + 1),
                        "t": parseFloat(lines[i].slice(0, sp))
                    });
                }
                root.inboxNotes = out;
                if (root.recentIndex >= root.recents.length)
                    root.recentIndex = -1;
            }
        }
    }

    Timer {
        interval: 30000
        repeat: true
        running: SurfaceState.current === "inbox"
        onTriggered: root.nowSec = Date.now() / 1000
    }
}

pragma Singleton
import QtQuick
import qs.core
import Quickshell

// What the downloads panel is looking at: the rows as it draws them, the tab and the
// search filter, the chosen row and the ticked ones, and the numbers for the top strip.
// The panel (surfaces/downloads) only draws this and routes keys.
Singleton {
    id: root

    // The search field's text (the panel keeps it in step)
    property string query: ""
    property int tab: 0
    property int cursor: 0
    property string chosenGid: ""
    // Rows ticked with Ctrl+Space (gid -> true); a key then acts on all of them
    property var ticked: ({})
    // A failed download that the next link typed here replaces
    property string relinkGid: ""
    // How the list is ordered: by what they are doing, or by name, size, progress
    property string sortMode: "status"
    readonly property var sortModes: ["status", "name", "size", "progress"]

    readonly property var tabIds: ["all", "active", "queued", "failed", "done"]
    readonly property var tabNames: ["All", "Active", "Waiting", "Failed", "Done"]
    // What filters the list: what is typed in the search
    readonly property string filterText: query.trim()
    readonly property var items: Downloads.rows.map(r => describe(r))
    // More than three finished ones fold into one line at the end of the All tab (until you
    // search); a few are better shown than hidden behind a line
    readonly property bool collapseDone: tab === 0 && filterText === "" && items.filter(i => i.group === "done").length > 3
    readonly property int doneHidden: collapseDone ? items.filter(i => i.group === "done").length : 0
    readonly property var shown: {
        const q = filterText.toLowerCase();
        const t = tabIds[tab];
        const order = {
            "active": 0,
            "queued": 1,
            "failed": 2,
            "done": 3
        };
        const m = sortMode;
        // By default grouped by what they are doing; within a group, the order aria2 gave
        return items.map((r, i) => [r, i]).filter(x => (t === "all" || x[0].group === t) && !(collapseDone && x[0].group === "done") && (q === "" || x[0].name.toLowerCase().indexOf(q) >= 0)).sort((a, b) => (m === "name" ? a[0].name.localeCompare(b[0].name) : (m === "size" ? b[0].total - a[0].total : (m === "progress" ? b[0].fraction - a[0].fraction : order[a[0].group] - order[b[0].group]))) || a[1] - b[1]).map(x => x[0]);
    }
    readonly property var tabLabels: tabIds.map((t, i) => tabNames[i] + (t === "all" ? "" : " " + items.filter(r => r.group === t).length))
    // Counted on all downloads, so the panel keeps its size while you filter
        readonly property var chosen: shown[cursor] ?? null
    // What a key acts on: the ticked rows that still exist, else the chosen one
    readonly property var targets: {
        const t = items.filter(i => ticked[i.gid] === true).map(i => i.gid);
        return t.length > 0 ? t : (chosen ? [chosen.gid] : []);
    }
    readonly property bool idle: items.length === 0
    // The add field's text, and whether it is something the add field takes
    property string draft: ""
    readonly property bool linkLike: isLink(draft)

    // The speed history as heights 0..1, the fastest sample being 1
    readonly property var speedHistory: {
        const h = Downloads.speedHistory;
        const top = Math.max(1, ...h);
        const out = h.map(v => v / top);
        while (out.length < Downloads.historyLength)
            out.unshift(0);
        return out;
    }
    // The live speed, as number and unit; the number glides to each new reading
    property real speedNow: Downloads.stat.downloadSpeed

    Behavior on speedNow {
        NumberAnimation {
            duration: Tokens.ms(600)
            easing.type: Easing.OutCubic
        }
    }
    readonly property var speedParts: {
        const t = Aria2.rate(speedNow);
        const i = t.indexOf(" ");
        return i < 0 ? [t, ""] : [t.slice(0, i), t.slice(i + 1)];
    }
    readonly property real leftBytes: Downloads.rows.reduce((a, r) => a + (r.live && r.state !== "paused" && r.total > 0 ? Math.max(0, r.total - r.done) : 0), 0)
    // A state worth saying above the speed instead of the quiet "idle", or "". Events (added,
    // already in the list, failed) are not here: the panel shows those as a toast.
    readonly property string noteLine: {
        if (relinkGid !== "")
            return "New link for " + (Downloads.rowMap[relinkGid]?.name ?? "");
        if (targets.length > 1)
            return targets.length + " ticked. Keys act on all of them";
        if (linkLike)
            return "Press Enter to add it";
        return sortMode !== "status" ? "Sorted by " + sortMode : "";
    }
    readonly property string headLabel: Downloads.down ? "aria2 is not running" : (noteLine !== "" ? noteLine : (Downloads.stat.downloadSpeed > 0 ? "downloading" : "idle"))
    readonly property string leftText: {
        if (leftBytes <= 0)
            return "all caught up";
        const s = Downloads.stat.downloadSpeed;
        return Aria2.bytes(leftBytes) + " left" + (s > 0 ? "  \u00b7  " + Aria2.dur(Math.round(leftBytes / s)) : "");
    }
    readonly property string statsText: "\u2191 " + Aria2.rate(Downloads.stat.uploadSpeed) + "   " + items.filter(i => i.group === "active").length + " active   " + items.filter(i => i.group === "queued").length + " queued" + (DownloadUsage.text !== "" ? "   " + DownloadUsage.text : "")

    // One download as the list draws it: plain values only, so a row needs no services
    function describe(r: var): var {
        const st = r.state;
        const live = st === "downloading" || st === "merging" || st === "checking";
        const node = live ? "live" : (st === "seeding" ? "seed" : (st === "paused" ? "paused" : (st === "failed" ? "failed" : (st === "done" || st === "cancelled" ? "done" : "wait"))));
        const pct = Math.floor(r.fraction * 100) + "%";
        let top = "";
        if (st === "downloading")
            top = r.metadata ? "" : Aria2.rate(r.speed);
        else if (st === "seeding")
            top = "\u2191 " + Aria2.rate(r.upSpeed);
        else if (st === "done")
            top = Aria2.bytes(r.total);
        else if (st === "failed")
            top = "Failed";
        else if (st === "queued")
            top = "#" + r.pos;
        else if (st === "paused")
            top = pct;
        const info = [["Progress", Aria2.bytes(r.done) + (r.total > 0 ? " of " + Aria2.bytes(r.total) + "  \u00b7  " + pct : "")], ["Speed", Aria2.rate(r.speed) + (r.isBt ? "  \u00b7  \u2191 " + Aria2.rate(r.upSpeed) + "  \u00b7  ratio " + r.ratio.toFixed(2) : "") + (r.conns > 0 ? "  \u00b7  " + r.conns + " connections" : "")], ["Folder", r.dir !== "" ? Aria2.tidy(r.dir) : "not known yet"], ["Link", r.link !== "" ? r.link : "none"]];
        if (r.error !== "")
            info.push(["Error", r.error]);
        return {
            "gid": r.gid,
            "name": r.name,
            "meta": Aria2.statusLine(r),
            "state": st,
            "group": DownloadActions.group(st),
            "fraction": r.fraction,
            "total": r.total,
            "node": node,
            "barOn": st === "downloading" || st === "paused" || st === "queued" || st === "checking" || st === "merging",
            "dimBar": st === "paused" || st === "queued",
            "breathing": st === "checking" || st === "merging" || r.metadata,
            "top": top,
            "bottom": st === "downloading" && !r.metadata ? pct : "",
            "pausable": st === "downloading" || st === "seeding" || st === "checking" || st === "queued" || st === "merging",
            "paused": st === "paused",
            "failed": st === "failed",
            "relinkable": st === "failed" && !r.isBt && r.uris.length > 0 && String(r.gid).indexOf("yt:") !== 0,
            "openable": r.complete && r.path !== "",
            "hasPath": r.path !== "",
            "hasLink": r.link !== "",
            "copyTip": r.isBt ? "Copy magnet link" : "Copy link",
            "removeTip": r.live ? "Cancel" : "Remove from list",
            "info": info
        };
    }

    // The caption a row opens a group with (All tab only), and how many the group has
    function captionAt(i: int): string {
        if (tab !== 0 || sortMode !== "status" || i < 0 || i >= shown.length || (i > 0 && shown[i - 1].group === shown[i].group))
            return "";
        return ({
                "active": "downloading",
                "queued": "waiting",
                "failed": "failed",
                "done": "finished"
            })[shown[i].group] ?? "";
    }

    function captionCount(i: int): int {
        return i >= 0 && i < shown.length ? shown.filter(r => r.group === shown[i].group).length : 0;
    }

    function cycleSort(): void {
        sortMode = sortModes[(sortModes.indexOf(sortMode) + 1) % sortModes.length];
        Downloads.say("Sorted by " + sortMode, false);
    }

    function isLink(text: string): bool {
        return /^\s*(magnet:|https?:|ftp:|sftp:|curl\s|\/.+\.(torrent|metalink|meta4)\b)/i.test(text);
    }

    function reset(): void {
        draft = "";
        query = "";
        tab = 0;
        cursor = 0;
        chosenGid = "";
        ticked = {};
        relinkGid = "";
    }

    function move(step: int): void {
        if (shown.length > 0)
            cursor = (cursor + step + shown.length) % shown.length;
    }

    function toggleTick(gid: string): void {
        const t = Object.assign({}, ticked);
        if (t[gid])
            delete t[gid];
        else
            t[gid] = true;
        ticked = t;
    }

    function tick(gid: string): void {
        toggleTick(gid);
        move(1);
    }

    function tickAll(): void {
        const all = shown.length > 0 && shown.every(i => ticked[i.gid] === true);
        const t = {};
        if (!all)
            shown.forEach(i => t[i.gid] = true);
        ticked = t;
    }

    function pickTab(index: int): void {
        tab = index;
        cursor = 0;
        chosenGid = "";
    }

    onQueryChanged: {
        cursor = 0;
        chosenGid = "";
    }
    onCursorChanged: chosenGid = shown[cursor]?.gid ?? ""
    // The list is rebuilt on every poll: keep the chosen row chosen while it still exists
    onShownChanged: {
        const i = shown.findIndex(r => r.gid === chosenGid);
        cursor = i >= 0 ? i : Math.min(cursor, Math.max(0, shown.length - 1));
        chosenGid = shown[cursor]?.gid ?? "";
    }
}

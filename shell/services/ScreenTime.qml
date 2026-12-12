pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The brain of the screen time panel: no UI in here. `screentime panel <day|week|month> <offset>`
// (the logger from the NixOS config) prints one period as JSON; this runs it, keeps what came
// back per period so going back and forth is instant, and works out what the panel shows: the
// total and how it compares, the bars, the apps and their windows, the facts.
// What the panel does with it is in surfaces/screentime.

Singleton {
    id: root

    readonly property bool isOpen: SurfaceState.current === "screentime"
    readonly property var ranges: ["day", "week", "month"]
    readonly property int goalMinutes: Config.dailyGoalMinutes
    readonly property int appsShort: 5
    readonly property int appsLong: 12
    readonly property int titlesShort: 3
    readonly property int titlesLong: 12

    property string range: "day"
    property int offset: 0
    // The app the keys are on (an index into visibleApps), -1 for none
    property int sel: -1
    // The app whose windows are all listed (by class), "" for none
    property string expandedApp: ""
    property bool showAll: false
    // The bar under the pointer, -1 when none
    property int hoverIndex: -1
    property bool loadFailed: false
    property bool pendingRefresh: false
    // "range:offset" -> payload, so a period seen before shows at once while a fresh copy loads
    property var cache: ({})
    // The payload on screen: it stays put while the next one loads, so a period change never flashes empty
    property var view: emptyView
    property string viewKey: ""

    readonly property var emptyView: ({
            "range": "day",
            "offset": 0,
            "total": 0,
            "prev_total": 0,
            "avg": 0,
            "label": "",
            "sublabel": "",
            "vs": "",
            "apps": [],
            "app_count": 0,
            "categories": [],
            "days": [],
            "hours": new Array(24).fill(0),
            "sessions": 0,
            "longest": 0,
            "first": "",
            "last": "",
            "now": null,
            "any_data": true,
            "has_older": false
        })
    readonly property string key: range + ":" + offset
    readonly property var fetched: cache[key]
    readonly property bool loaded: viewKey !== ""

    // ---- What the panel shows ---------------------------------------------
    readonly property bool dayView: view.range === "day"
    readonly property bool hasData: view.total > 0
    readonly property real goalSec: goalMinutes * 60
    readonly property bool overGoal: dayView && goalSec > 0 && view.total > goalSec
    readonly property bool hasDelta: view.prev_total > 0 && view.total > 0
    readonly property real deltaPct: hasDelta ? (view.total - view.prev_total) / view.prev_total * 100 : 0
    readonly property color deltaColor: Math.abs(deltaPct) < 2 ? Tokens.dim : (deltaPct < 0 ? Tokens.ok : Tokens.critical)
    readonly property string deltaText: !hasDelta ? "" : (Math.abs(deltaPct) < 2 ? "About the same" : (deltaPct < 0 ? "▼ " : "▲ ") + Math.round(Math.abs(deltaPct)) + "%" + (deltaPct < 0 ? " less" : " more") + " than " + view.vs)

    // Chart: 24 hours for a day, one bar per day otherwise
    readonly property var bars: dayView ? view.hours : view.days.map(d => d[1])
    readonly property real barMax: Math.max(1, Math.max.apply(null, bars))
    readonly property bool goalInRange: !dayView && goalSec > 0 && goalSec <= barMax * 1.6
    // A day's hour bar is a share of that hour, so its scale is fixed at 60 minutes
    readonly property real chartMax: dayView ? 3600 : (goalInRange ? Math.max(barMax, goalSec) : barMax)
    readonly property real goalLine: goalInRange ? goalSec : -1
    readonly property int peakIndex: {
        let best = -1;
        let top = 0;
        for (let i = 0; i < bars.length; i++) {
            if (bars[i] > top) {
                top = bars[i];
                best = i;
            }
        }
        return best;
    }
    readonly property bool hovering: hoverIndex >= 0 && hoverIndex < bars.length
    // The bar the words are about: the one under the pointer, else the busiest
    readonly property int markIndex: hovering ? hoverIndex : peakIndex
    readonly property int nowIndex: view.offset !== 0 ? -1 : (dayView ? new Date().getHours() : bars.length - 1)
    readonly property var axis: bars.map((b, i) => showAxis(i) ? axisLabel(i) : "")

    readonly property var visibleApps: view.apps.slice(0, showAll ? appsLong : appsShort)
    readonly property int moreApps: Math.max(0, Math.min(appsLong, view.apps.length) - appsShort)
    readonly property real topAppSec: view.apps.length > 0 ? Math.max(1, view.apps[0].sec) : 1
    readonly property bool msgMode: loadFailed || (loaded && !hasData)
    readonly property string msgTitle: loadFailed ? "Couldn't read screen time data" : (view.any_data ? "Nothing recorded for this period" : "No data yet")
    readonly property string msgSub: loadFailed ? "Run `screentime panel day 0` in a terminal to see the error." : (view.any_data ? "" : "The logger starts with Hyprland. To start it now, run `screentime log` in a terminal.")

    readonly property string heroSub: {
        if (!loaded)
            return "";
        if (!dayView)
            return "average " + fmt(view.avg) + " a day";
        if (goalSec <= 0)
            return "screen time";
        return overGoal ? "over your " + fmt(goalSec) + " goal by " + fmt(view.total - goalSec) : fmt(goalSec - view.total) + " left of your " + fmt(goalSec) + " goal";
    }
    // The line under the chart: which period it is (the bar under the pointer has its own bubble)
    readonly property string chartText: {
        return view.label + (view.sublabel !== "" ? "  ·  " + view.sublabel : "");
    }
    // Just the bar's time, for the bubble above it
    readonly property string hoverShort: hovering ? (dayView ? pad2(hoverIndex) + ":00" : dayAt(hoverIndex)) + "  \u00b7  " + fmt(bars[hoverIndex]) : ""
    readonly property var tiles: {
        const t = dayView ? [
            {"v": view.first !== "" ? view.first + "–" + view.last : "None", "k": "Active"},
            {"v": fmt(view.longest), "k": "Longest stretch"},
            {"v": String(view.sessions), "k": "Sessions"},
            {"v": String(view.app_count), "k": "Apps used"}
        ] : [
            {"v": fmt(view.avg), "k": "Daily average"},
            {"v": dayAt(peakIndex) !== "" ? dayAt(peakIndex) : "None", "k": "Busiest day"},
            {"v": fmt(view.longest), "k": "Longest stretch"},
            {"v": String(view.sessions), "k": "Sessions"}
        ];
        if (dayView && peakIndex >= 0)
            t.push({"v": pad2(peakIndex) + ":00", "k": "Busiest hour"});
        return t;
    }
    // The categories as bar segments and legend entries
    readonly property var segments: view.categories.map(c => ({
                "frac": c.sec / Math.max(1, view.total),
                "color": catColor(c.idx),
                "name": c.name,
                "time": fmt(c.sec)
            }))
    // The apps as plain rows for the list
    readonly property var appRows: visibleApps.map((a, i) => ({
                "letter": (a.name !== "" ? a.name : "?").charAt(0).toUpperCase(),
                "name": a.name !== "" ? a.name : a["class"],
                "time": fmt(a.sec),
                "frac": a.sec / topAppSec,
                "share": view.total > 0 ? Math.round(a.sec / view.total * 100) + "%" : "",
                "color": catColor(a.cat),
                "category": catName(a.cat),
                "expanded": expandedApp !== "" && expandedApp === a["class"],
                "titles": a.titles.slice(0, expandedApp !== "" && expandedApp === a["class"] ? titlesLong : titlesShort).map(t => ({
                            "title": t[0] !== "" ? t[0] : "(untitled)",
                            "time": fmt(t[1])
                        })),
                "hidden": Math.max(0, a.titles.length - (expandedApp !== "" && expandedApp === a["class"] ? titlesLong : titlesShort))
            }))

    // ---- Helpers ------------------------------------------------------------
    function pad2(n: int): string {
        return (n < 10 ? "0" : "") + n;
    }

    function fmt(sec: real): string {
        const m = Math.round(sec / 60);
        if (sec > 0 && m === 0)
            return "<1m";
        const h = Math.floor(m / 60);
        return h > 0 ? h + "h " + pad2(m % 60) + "m" : m + "m";
    }

    // Date label for bar i of a week or month view ("" while the data is switching)
    function dayAt(i: int): string {
        if (i < 0 || i >= view.days.length)
            return "";
        return Qt.formatDate(new Date(view.days[i][0] + "T00:00:00"), "ddd d MMM");
    }

    // One colour per category, stable across periods (the index comes from the logger)
    function catColor(idx: int): color {
        const palette = [Matugen.color4, Matugen.color2, Matugen.color3, Matugen.color5, Matugen.color6, Matugen.color1];
        return idx >= 0 && idx < palette.length ? palette[idx] : Tokens.dim;
    }

    function catName(idx: int): string {
        for (const c of view.categories) {
            if (c.idx === idx)
                return c.name;
        }
        return "";
    }

    function showAxis(i: int): bool {
        if (dayView)
            return i % 6 === 0;
        if (view.range === "week")
            return true;
        return i % 5 === 0 || i === bars.length - 1;
    }

    function axisLabel(i: int): string {
        if (dayView)
            return pad2(i);
        if (i >= view.days.length)
            return "";
        const d = new Date(view.days[i][0] + "T00:00:00");
        return view.range === "week" ? Qt.formatDate(d, "ddd") : String(d.getDate());
    }

    // ---- Data ---------------------------------------------------------------
    function refresh(): void {
        if (fetcher.running) {
            pendingRefresh = true;
            return;
        }
        fetcher.command = ["screentime", "panel", range, String(offset)];
        fetcher.running = true;
    }

    // Put the payload for the period being looked at on screen
    onFetchedChanged: {
        if (!fetched)
            return;
        viewKey = key;
        view = fetched;
    }

    // The list can change under the keys (a new period, a fresh copy): keep them on an app that is there
    onVisibleAppsChanged: {
        if (sel >= visibleApps.length)
            sel = visibleApps.length - 1;
    }

    // ---- Actions ------------------------------------------------------------
    function reset(): void {
        sel = -1;
        expandedApp = "";
        hoverIndex = -1;
        showAll = false;
    }

    // The app the keys are on stays put when the period changes (it is kept inside the new list)
    function go(r: string, o: int): void {
        expandedApp = "";
        hoverIndex = -1;
        range = r;
        offset = o;
        refresh();
    }

    function setRange(r: string): void {
        if (r !== range)
            go(r, 0);
    }

    function cycleRange(dir: int): void {
        go(ranges[(ranges.indexOf(range) + dir + ranges.length) % ranges.length], 0);
    }

    // dir: 1 = one period back, -1 = one period forward
    function step(dir: int): void {
        const next = offset + dir;
        if (next >= 0 && (dir < 0 || view.has_older))
            go(range, next);
    }

    function goToday(): void {
        if (offset !== 0)
            go(range, 0);
    }

    function toggleAll(): void {
        if (view.apps.length > appsShort)
            showAll = !showAll;
    }

    function move(d: int): void {
        const n = visibleApps.length;
        if (n > 0)
            sel = Math.max(0, Math.min(n - 1, sel + d));
    }

    // Enter on no app yet starts at the first one
    function toggleWindows(i: int): void {
        if (visibleApps.length === 0)
            return;
        if (i < 0 || i >= visibleApps.length)
            sel = i = 0;
        const c = visibleApps[i]["class"];
        expandedApp = expandedApp === c ? "" : c;
    }

    // Opening: always today, in the last range used. The surface calls this when it loads (this
    // singleton may not exist yet when the panel opens); a later open is caught by isOpen.
    function opened(): void {
        reset();
        if (offset !== 0)
            offset = 0;
        refresh();
    }

    onIsOpenChanged: if (isOpen)
        opened()

    // Keep the numbers fresh while the panel is open
    Timer {
        interval: 15000
        repeat: true
        running: root.isOpen
        onTriggered: root.refresh()
    }

    Process {
        id: fetcher

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    const c = Object.assign({}, root.cache);
                    c[d.range + ":" + d.offset] = d;
                    root.cache = c;
                    root.loadFailed = false;
                } catch (e) {
                    root.loadFailed = true;
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.loadFailed = true;
            if (root.pendingRefresh) {
                root.pendingRefresh = false;
                root.refresh();
            }
        }
    }
}

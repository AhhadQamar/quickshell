pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Installed apps for the launcher: the index, the ranking of a query, how often each
// app was started (the tie-break), and starting one. A sum typed as the query is
// answered by Calc. No visuals.

Singleton {
    id: root

    property string query: ""
    property var counts: ({})

    // Debug: how many desktop entries the launcher can see (0 = DesktopEntries is empty)
    onAppsChanged: console.log("Apps: " + apps.length + " desktop entries indexed")

    readonly property string countsPath: Config.cacheDir + "/launcher-counts.json"

    // One entry per name, hidden ones left out
    readonly property var apps: {
        const seen = {};
        const out = [];
        const all = DesktopEntries.applications.values;
        for (let i = 0; i < all.length; i++) {
            const a = all[i];
            const key = (a.name || "").toLowerCase();
            if (a.noDisplay || key === "" || seen[key])
                continue;
            seen[key] = true;
            out.push(a);
        }
        return out;
    }

    // The lower-case fields each app is searched by, in the same order as `apps`
    readonly property var index: apps.map(function (e) {
        let kw = "";
        try {
            kw = Array.prototype.join.call(e.keywords || [], " ").toLowerCase();
        } catch (err) {}
        return {
            "name": (e.name || "").toLowerCase(),
            "gen": (e.genericName || "").toLowerCase(),
            "kw": kw,
            "id": (e.id || "").toLowerCase()
        };
    })

    readonly property string calcResult: {
        const v = Calc.evaluate(query);
        return isNaN(v) ? "" : Calc.format(v);
    }

    // Best first. An empty query lists every app, most used first.
    readonly property var results: {
        const q = query.toLowerCase().trim();
        const words = q.split(/\s+/).filter(w => w !== "");
        const list = [];
        for (let i = 0; i < apps.length; i++) {
            const rk = q === "" ? 0 : rank(index[i], q, words);
            if (rk < 0)
                continue;
            const n = counts[apps[i].id] || 0;
            // An app you start often moves up among the name matches (looser matches,
            // scored under 1, keep their place below them)
            list.push({
                "a": apps[i],
                "s": rk >= 1 ? rk + useBoost(n) : rk,
                "n": n
            });
        }
        list.sort((x, y) => (y.s - x.s) || (y.n - x.n) || x.a.name.localeCompare(y.a.name));
        return list.map(x => x.a);
    }

    // Fuzzy score of already lower-cased text against the query's words; -1 = no match
    function scoreWords(t, words): real {
        let total = 0;
        for (let i = 0; i < words.length; i++) {
            const s = Fuzzy.one(t, words[i]);
            if (s < 0)
                return -1;
            total += s;
        }
        return total;
    }

    // How much a count of starts adds to a name match: a little at first, 3 at most, so
    // a clearly better match still wins over a favourite
    function useBoost(n): real {
        return Math.min(3, Math.log(1 + n) * 0.6);
    }

    // Higher is better, -1 = no match. A name outranks the looser fields.
    function rank(f, q, words): real {
        const sc = scoreWords(f.name, words);
        if (sc >= 0)
            return 1 + sc + (f.name === q ? 100 : (f.name.indexOf(q) === 0 ? 40 : 0));
        if (f.gen !== "" && scoreWords(f.gen, words) >= 0)
            return 0.6;
        if (f.kw !== "" && scoreWords(f.kw, words) >= 0)
            return 0.5;
        if (scoreWords(f.id, words) >= 0)
            return 0.4;
        return -1;
    }

    function iconFor(entry): string {
        const i = entry ? entry.icon : "";
        if (!i)
            return Quickshell.iconPath("application-x-executable");
        if (i.charAt(0) === "/")
            return "file://" + i;
        return Quickshell.iconPath(i, "application-x-executable");
    }

    function launch(entry): void {
        if (!entry)
            return;
        const c = Object.assign({}, counts);
        c[entry.id] = (c[entry.id] || 0) + 1;
        counts = c;
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$2")" && printf %s "$1" > "$2"', "sh", JSON.stringify(c), countsPath]);
        if (entry.runInTerminal)
            Quickshell.execDetached([Config.terminal, "-e"].concat(Array.prototype.slice.call(entry.command)));
        else
            entry.execute();
        SurfaceState.close();
    }

    // Enter: copy a calculator answer, or start the app
    function activate(entry): void {
        if (calcResult !== "") {
            Quickshell.execDetached(["wl-copy", calcResult]);
            SurfaceState.close();
        } else {
            launch(entry);
        }
    }

    FileView {
        path: root.countsPath

        onLoaded: {
            try {
                root.counts = JSON.parse(text());
            } catch (e) {
                root.counts = ({});
            }
        }
    }
}

pragma Singleton
import QtQuick

// Small pure helpers of the system updater: reading what nix prints, and wording numbers.
// Never put curly braces above "pragma Singleton".

QtObject {
    // Which root inputs of the flake moved between two lock files: [{ name, from, to, days }]
    function lockChanges(a, b): var {
        const out = [];
        const ra = a.nodes[a.root] || {};
        const rb = b.nodes[b.root] || {};
        for (const name of Object.keys(rb.inputs || {})) {
            const kb = rb.inputs[name];
            const ka = (ra.inputs || {})[name];
            // "follows" entries are arrays; the input they point at is listed itself
            if (typeof kb !== "string")
                continue;
            const nb = (b.nodes[kb] || {}).locked;
            const na = typeof ka === "string" ? (a.nodes[ka] || {}).locked : undefined;
            if (!nb || (na && na.rev === nb.rev))
                continue;
            out.push({
                "name": name,
                "from": na && na.rev ? na.rev.slice(0, 7) : "new",
                "to": nb.rev ? nb.rev.slice(0, 7) : "?",
                "days": na && na.lastModified && nb.lastModified ? Math.max(0, Math.round((nb.lastModified - na.lastModified) / 86400)) : 0
            });
        }
        return out;
    }

    // `nix store diff-closures`: "name: 1.0 → 2.0, +3.5 KiB" becomes
    // { rows: [{ name, change, size, kind: up|add|rem }], up, add, rem }
    function parseDiff(text: string): var {
        const rows = [];
        let up = 0, add = 0, rem = 0;
        for (const line of text.split("\n")) {
            const i = line.indexOf(": ");
            if (i < 1)
                continue;
            let rest = line.slice(i + 2);
            let size = "";
            const m = rest.match(/,\s*([+-][\d.]+\s*[KMGT]?i?B)\s*$/);
            if (m) {
                size = m[1];
                rest = rest.slice(0, m.index);
            }
            let kind = "up";
            if (rest.startsWith("∅ →")) {
                kind = "add";
                add++;
            } else if (rest.endsWith("→ ∅")) {
                kind = "rem";
                rem++;
            } else {
                up++;
            }
            rows.push({
                "name": line.slice(0, i),
                "change": rest,
                "size": size,
                "kind": kind
            });
        }
        return {
            "rows": rows,
            "up": up,
            "add": add,
            "rem": rem
        };
    }

    // "1.4 GB"
    function fmtBytes(n: real): string {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        let v = n;
        while (v >= 1024 && i < u.length - 1) {
            v /= 1024;
            i++;
        }
        return (i === 0 ? Math.round(v) : v.toFixed(v < 10 ? 1 : 0)) + " " + u[i];
    }

    // "today", "yesterday", "5 days ago"
    function age(ms: real): string {
        const d = Math.floor((Date.now() - ms) / 86400000);
        if (d <= 0)
            return "today";
        return d === 1 ? "yesterday" : d + " days ago";
    }
}

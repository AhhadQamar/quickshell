// The screenshot tool's behaviour on top of its state (ShotBase): the region and how it is
// pulled, the windows to point at, where it goes, and the steps of opening and closing.
// What needs a window or a process is a signal the window answers: opened, arrived, leaving,
// hideRequested, and the four pulses that restart its animations.
import QtQuick
import qs.core

ShotBase {
    signal opened
    signal arrived
    signal leaving
    signal hideRequested
    signal lockPulse
    signal swapPulse
    signal guidePulse
    signal snapPulse

    onViewWChanged: rebuildGuides()
    onViewHChanged: rebuildGuides()
    onGuideXChanged: {
        if (guideX >= 0)
            guidePulse();
    }
    onGuideYChanged: {
        if (guideY >= 0)
            guidePulse();
    }

    onModeChanged: {
        if (isOpen) {
            swapPulse();
            lockPulse();
        }
        hoverAt(px, py);
    }

    // Pointing at another window: the frame locks onto it
    onHoverWinChanged: {
        if (hoverWin && isOpen)
            lockPulse();
    }

    onSnapRatioChanged: {
        if (snapRatio !== "") {
            lastRatio = snapRatio;
            snapPulse();
        }
    }

    // The lines a region clicks onto: the screen's edges and middle, and the
    // edges of every window on it
    function rebuildGuides() {
        const xs = [0, viewW / 2, viewW];
        const ys = [0, viewH / 2, viewH];
        for (let i = 0; i < windows.length; i++) {
            const w = windows[i];
            xs.push(w.x, w.x + w.w);
            ys.push(w.y, w.y + w.h);
        }
        guideXs = xs;
        guideYs = ys;
    }

    // The line closest to any of `edges`, if it is within reach: how far to
    // shift, and which line. Holding Alt turns snapping off.
    function nearest(edges, lines) {
        if (noSnap)
            return null;
        let best = null;
        for (let i = 0; i < lines.length; i++) {
            for (let j = 0; j < edges.length; j++) {
                const d = lines[i] - edges[j];
                if (Math.abs(d) <= snapReach && (best === null || Math.abs(d) < Math.abs(best.d)))
                    best = {
                        "d": d,
                        "line": lines[i]
                    };
            }
        }
        return best;
    }

    // ---- Selection ------------------------------------------------------
    function setSel(x0, y0, x1, y1) {
        selX = Math.round(Math.min(x0, x1));
        selY = Math.round(Math.min(y0, y1));
        selW = Math.round(Math.abs(x1 - x0));
        selH = Math.round(Math.abs(y1 - y0));
    }

    function clearSel() {
        selX = 0;
        selY = 0;
        selW = 0;
        selH = 0;
    }

    // What a press at (mx, my) would do to the region: pull an edge or
    // corner (within 9px of it), move it (inside), or start a new one.
    function hitAt(mx, my) {
        if (!hasSel)
            return "new";
        const t = 9;
        const inX = mx >= selX - t && mx <= selX + selW + t;
        const inY = my >= selY - t && my <= selY + selH + t;
        let s = "";
        if (inX && Math.abs(my - selY) <= t)
            s += "t";
        else if (inX && Math.abs(my - (selY + selH)) <= t)
            s += "b";
        if (inY && Math.abs(mx - selX) <= t)
            s += "l";
        else if (inY && Math.abs(mx - (selX + selW)) <= t)
            s += "r";
        if (s !== "")
            return s;
        if (mx >= selX && mx <= selX + selW && my >= selY && my <= selY + selH)
            return "move";
        return "new";
    }

    function cursorFor(g) {
        if (mode !== 0)
            return Qt.PointingHandCursor;
        if (g === "tl" || g === "br")
            return Qt.SizeFDiagCursor;
        if (g === "tr" || g === "bl")
            return Qt.SizeBDiagCursor;
        if (g === "t" || g === "b")
            return Qt.SizeVerCursor;
        if (g === "l" || g === "r")
            return Qt.SizeHorCursor;
        if (g === "move")
            return Qt.SizeAllCursor;
        return Qt.CrossCursor;
    }

    function pressAt(mx, my) {
        if (mode !== 0)
            return;
        grab = hitAt(mx, my);
        gx = mx;
        gy = my;
        ox = selX;
        oy = selY;
        ow = selW;
        oh = selH;
        dragging = true;
        if (grab === "new") {
            const sx = nearest([mx], guideXs);
            const sy = nearest([my], guideYs);
            ax = sx ? sx.line : mx;
            ay = sy ? sy.line : my;
            selX = ax;
            selY = ay;
            selW = 0;
            selH = 0;
        }
    }

    function dragTo(mx, my) {
        let cx = clamp(mx, 0, viewW);
        let cy = clamp(my, 0, viewH);
        let lineX = -1;
        let lineY = -1;
        if (grab === "move") {
            // Left, right or middle of the region, whichever is closest to a line
            let nx = ox + mx - gx;
            let ny = oy + my - gy;
            const hx = nearest([nx, nx + ow, nx + ow / 2], guideXs);
            const hy = nearest([ny, ny + oh, ny + oh / 2], guideYs);
            if (hx) {
                nx += hx.d;
                lineX = hx.line;
            }
            if (hy) {
                ny += hy.d;
                lineY = hy.line;
            }
            selX = Math.round(clamp(nx, 0, viewW - ow));
            selY = Math.round(clamp(ny, 0, viewH - oh));
        } else if (grab !== "") {
            // Only the sides being pulled snap
            const useX = grab === "new" || grab.indexOf("l") >= 0 || grab.indexOf("r") >= 0;
            const useY = grab === "new" || grab.indexOf("t") >= 0 || grab.indexOf("b") >= 0;
            const hx = useX ? nearest([cx], guideXs) : null;
            const hy = useY ? nearest([cy], guideYs) : null;
            if (hx) {
                cx = hx.line;
                lineX = hx.line;
            }
            if (hy) {
                cy = hy.line;
                lineY = hy.line;
            }
            if (grab === "new") {
                setSel(ax, ay, cx, cy);
            } else {
                let x0 = ox, x1 = ox + ow, y0 = oy, y1 = oy + oh;
                if (grab.indexOf("l") >= 0)
                    x0 = cx;
                if (grab.indexOf("r") >= 0)
                    x1 = cx;
                if (grab.indexOf("t") >= 0)
                    y0 = cy;
                if (grab.indexOf("b") >= 0)
                    y1 = cy;
                setSel(x0, y0, x1, y1);
            }
        }
        guideX = lineX;
        guideY = lineY;
    }

    function release() {
        dragging = false;
        grab = "";
        guideX = -1;
        guideY = -1;
        // A click, or a sliver: not a selection
        if (!hasSel)
            clearSel();
        else if (mode === 0)
            lockPulse();
    }

    function nudge(dx, dy) {
        if (mode !== 0 || !hasSel)
            return;
        selX = clamp(selX + dx, 0, viewW - selW);
        selY = clamp(selY + dy, 0, viewH - selH);
    }

    // ---- Windows --------------------------------------------------------
    function hoverAt(mx, my) {
        if (mode !== 1) {
            hoverWin = null;
            return;
        }
        let found = null;
        for (let i = 0; i < windows.length; i++) {
            const w = windows[i];
            if (mx >= w.x && mx <= w.x + w.w && my >= w.y && my <= w.y + w.h) {
                found = w;
                break;
            }
        }
        hoverWin = found;
    }

    // `hyprctl -j clients; @@; monitors`: the windows on this screen's workspace
    // (and the special workspace over it, if one is open), frontmost first.
    function parseWindows(raw) {
        const parts = raw.split("@@");
        let clients, monitors;
        try {
            clients = JSON.parse(parts[0]);
            monitors = JSON.parse(parts[1]);
        } catch (e) {
            console.warn("Screenshot: could not read hyprctl output: " + e);
            return;
        }
        const scr = targetScreen;
        const mon = scr ? monitors.find(m => m.name === scr.name) : null;
        if (!mon)
            return;
        const special = mon.specialWorkspace ? mon.specialWorkspace.id : 0;
        const active = mon.activeWorkspace ? mon.activeWorkspace.id : -1;
        const out = [];
        for (let i = 0; i < clients.length; i++) {
            const c = clients[i];
            if (c.mapped === false || c.hidden === true || !c.workspace || c.monitor !== mon.id)
                continue;
            const ws = c.workspace.id;
            const onSpecial = special !== 0 && ws === special;
            if (ws !== active && !onSpecial)
                continue;
            // Keep it on the screen
            const x0 = Math.max(0, c.at[0] - mon.x);
            const y0 = Math.max(0, c.at[1] - mon.y);
            const x1 = Math.min(viewW, c.at[0] + c.size[0] - mon.x);
            const y1 = Math.min(viewH, c.at[1] + c.size[1] - mon.y);
            if (x1 - x0 < minSel || y1 - y0 < minSel)
                continue;
            out.push({
                "x": x0,
                "y": y0,
                "w": x1 - x0,
                "h": y1 - y0,
                "title": c.title || "",
                "cls": c["class"] || c.initialClass || "",
                // special workspace first, then floating, then most recently focused
                "rank": (onSpecial ? 0 : 10000) + (c.floating ? 0 : 1000) + (c.focusHistoryID ?? 999)
            });
        }
        out.sort((a, b) => a.rank - b.rank);
        windows = out;
        rebuildGuides();
        hoverAt(px, py);
    }

    // Turn the dial one disc, wrapping round
    function turn(step) {
        mode = (mode + step + modes.length) % modes.length;
    }

    // ---- Destination ----------------------------------------------------
    function toggleCopy() {
        toClipboard = !toClipboard;
        if (!toClipboard && !toFile)
            toFile = true;
    }

    function toggleSave() {
        toFile = !toFile;
        if (!toFile && !toClipboard)
            toClipboard = true;
    }

    function setDest(dest) {
        if (dest === "copy") {
            toClipboard = true;
            toFile = false;
        } else if (dest === "save") {
            toClipboard = false;
            toFile = true;
        } else if (dest === "both") {
            toClipboard = true;
            toFile = true;
        }
    }

    // ---- Capture --------------------------------------------------------
    // Hides everything first (the panel would be in the picture), then after
    // a moment closes the window and lets grim take the shot.
    function capture() {
        if (capturing || !isOpen || !hasTarget || !targetScreen)
            return;
        const gx0 = Math.round(targetScreen.x + tx);
        const gy0 = Math.round(targetScreen.y + ty);
        pendingGeo = gx0 + "," + gy0 + " " + Math.max(1, Math.round(tw)) + "x" + Math.max(1, Math.round(th));
        lastCopy = toClipboard;
        lastSave = toFile;
        capturing = true;
        hideRequested();
    }

    // ---- Open and close -------------------------------------------------
    // which: "region" | "window" | "screen" (or "" to keep the last one)
    // dest: "copy" | "save" | "both" (or "" to keep the last choice)
    function open(which, dest) {
        const i = modes.findIndex(m => m.id === which);
        if (i >= 0)
            mode = i;
        setDest(dest);
        if (isOpen)
            return;
        targetScreen = homeScreen;
        clearSel();
        hoverWin = null;
        windows = [];
        rebuildGuides();
        guideX = -1;
        guideY = -1;
        px = -1;
        py = -1;
        capturing = false;
        revealed = false;
        dragging = false;
        grab = "";
        isOpen = true;
        opened();
    }

    // The still picture is in: now the panel arrives
    function beginReveal() {
        if (revealed || !isOpen)
            return;
        revealed = true;
        if (px < 0) {
            px = viewW / 2;
            py = viewH / 2;
        }
        if (reveal <= 0.001) {
            reveal = 0;
            spinIn = 3.2;
            fan = 1;
        }
        scan = 0;
        arrived();
    }

    function close() {
        if (!isOpen)
            return;
        isOpen = false;
        revealed = false;
        leaving();
    }

    function toggle() {
        if (isOpen)
            close();
        else
            open("", "");
    }
}

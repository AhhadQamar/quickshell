// The state of the screenshot tool: what it is set to, what is selected, where the pointer is,
// and the numbers the animations drive. There are no windows or processes in here: the window
// (standalone/Screenshot.qml) owns those and the pieces under it read this through `shot`.
import QtQuick
import qs.core

QtObject {
    id: shot

    // The size of the window, set by it
    property real viewW: 0
    property real viewH: 0
    // The screen that has focus now, set by the window; open() takes it as the target
    property var homeScreen: null
    // The frozen picture (an item), for the loupe to magnify
    property var frozenItem: null
    // Opens on the monitor that has focus (set in open())
    property var targetScreen: null
    // The window is shown while it is open and while it is still leaving
    readonly property bool shown: isOpen || reveal > 0.001

    // ---- Settings -------------------------------------------------------
    property string saveDir: ""
    readonly property bool notifyOnDone: true
    // A selection smaller than this (px) does not count
    readonly property int minSel: 4

    readonly property var modes: [
        {
            "id": "region",
            "label": "Region"
        },
        {
            "id": "window",
            "label": "Window"
        },
        {
            "id": "screen",
            "label": "Screen"
        }
    ]
    // Runs as: sh -c <script> sh <geometry> <copy 1|0> <folder or empty> <stamp>
    // Everything is an argument, never pasted into the script. Prints the file
    // it ends up with (the saved one, or the scratch copy when nothing is saved).
    readonly property var grabLines: ['sleep 0.15', 'geo="$1"; copy="$2"; dir="$3"; stamp="$4"', 'tmp="${XDG_RUNTIME_DIR:-/tmp}/qs-screenshot.png"', 'level=0; [ -n "$dir" ] && level=6', 'grim -l "$level" -g "$geo" "$tmp" || exit 1', 'f="$tmp"', 'if [ -n "$dir" ]; then', '  mkdir -p "$dir" || exit 1', '  f="$dir/Screenshot $stamp.png"', '  cp -- "$tmp" "$f" || exit 1', 'fi', 'if [ "$copy" = 1 ]; then wl-copy --type image/png < "$tmp" || exit 1; fi', 'printf "%s" "$f"']

    // ---- Settings (layout of the dial, as in the capture panel) ----------
    readonly property int stageW: Math.min(560, Math.round(viewW * 0.9))
    readonly property int topY: 46
    readonly property int ruleDrop: 40
    readonly property int ruleY: topY + ruleDrop
    readonly property real dialR: 900
    // The dome the dial starts as when it opens (and ends as when it closes)
    readonly property real rainbowR: 360
    readonly property real stepPx: 92
    readonly property int discSize: 44
    readonly property int selectedSize: 64
    readonly property int tickGap: 12
    readonly property int tickN: Math.ceil(stageW / tickGap) + 24
    readonly property int foot: 16

    // ---- State ----------------------------------------------------------
    property bool isOpen: false
    // 0 = hidden below the edge, 1 = in place
    property real reveal: 0
    // Slots the dial is swung to the left while arriving (and right when leaving)
    property real spinIn: 0
    // 1 = tight rainbow dome, 0 = the resting dial
    property real fan: 1
    // A slow pulse (0..1) for the selected disc's ring
    property real breath: 0
    // 1 when a target has just been picked, running to 0 (a little past it): the
    // brackets close in from outside, like an autofocus
    property real lock: 0
    // 1 when the frame clicks onto a ratio, running to 0
    property real snap: 0
    // The ring that leaves the frame on either of those
    readonly property real flash: Math.max(0, lock, snap)
    // Distance in pixels the spark has run round the frame; it never stops
    property real orbit: 0
    property string lastRatio: ""
    // 1 while you work the frame, easing back to 0 a while after: the palette's
    // spectrum runs round the frame by this much
    property real heat: dragging ? 1 : 0
    // Where the spectrum is round the frame (0..1, turns forever while it shows)
    property real chase: 0
    // The scan line over the frozen picture: 0 at the top, 1 = done
    property real scan: 1
    // Snapping: how close (px) an edge has to get, the lines on offer, the one
    // you are on now (-1 = none), and a flash when you click onto one
    readonly property int snapReach: 8
    property bool noSnap: false
    property var guideXs: [0]
    property var guideYs: [0]
    property real guideX: -1
    property real guideY: -1
    property real guideFlash: 0
    // 0 -> 1 each time the mode changes: the readout fades up
    property real swap: 1
    property int mode: 0
    // The frozen picture is in and the panel has started to arrive
    property bool revealed: false
    // Confirmed: everything is hidden while grim takes the picture
    property bool capturing: false

    // Where it goes. Both can be on; at least one always is.
    property bool toClipboard: true
    property bool toFile: false
    property bool lastCopy: true
    property bool lastSave: false
    property string pendingGeo: ""

    // The region, in pixels from the screen's top left
    property real selX: 0
    property real selY: 0
    property real selW: 0
    property real selH: 0
    // Window mode: what is under the pointer, and the windows of this screen
    // (frontmost first), each { x, y, w, h, title, cls }
    property var hoverWin: null
    property var windows: []
    // The pointer, in pixels from the screen's top left
    property real px: -1
    property real py: -1
    // A press that is moving the selection right now: new, move, or the edges
    // being pulled (t, b, l, r and the corners tl, tr, bl, br)
    property bool dragging: false
    property string grab: ""
    property real ax: 0
    property real ay: 0
    property real gx: 0
    property real gy: 0
    property real ox: 0
    property real oy: 0
    property real ow: 0
    property real oh: 0
    property string hoverGrab: "new"

    // ---- Derived --------------------------------------------------------
    readonly property var current: modes[mode]
    readonly property real dpr: targetScreen ? targetScreen.devicePixelRatio : 1
    readonly property bool hasSel: selW >= minSel && selH >= minSel
    readonly property bool hasTarget: mode === 0 ? hasSel : (mode === 1 ? hoverWin !== null : true)
    // What would be captured, in pixels from the screen's top left
    readonly property real tx: mode === 0 ? selX : (mode === 1 && hoverWin ? hoverWin.x : 0)
    readonly property real ty: mode === 0 ? selY : (mode === 1 && hoverWin ? hoverWin.y : 0)
    readonly property real tw: mode === 0 ? selW : (mode === 1 && hoverWin ? hoverWin.w : viewW)
    readonly property real th: mode === 0 ? selH : (mode === 1 && hoverWin ? hoverWin.h : viewH)
    readonly property string dimsText: Math.round(tw * dpr) + " \u00d7 " + Math.round(th * dpr)
    readonly property string detail: {
        if (mode === 0)
            return hasSel ? dimsText : "Drag to select an area";
        if (mode === 1)
            return hoverWin ? (hoverWin.title !== "" ? hoverWin.title : hoverWin.cls) : "Point at a window and click";
        return (targetScreen ? targetScreen.name : "") + "   \u00b7   " + dimsText;
    }
    // Ratios the region clicks onto (width, height, name)
    readonly property var ratios: [[1, 1, "1:1"], [4, 3, "4:3"], [3, 2, "3:2"], [16, 10, "16:10"], [16, 9, "16:9"], [21, 9, "21:9"], [3, 4, "3:4"], [2, 3, "2:3"], [10, 16, "10:16"], [9, 16, "9:16"]]
    readonly property string snapRatio: {
        if (mode !== 0 || !hasSel)
            return "";
        const r = selW / selH;
        for (let i = 0; i < ratios.length; i++) {
            if (Math.abs(r / (ratios[i][0] / ratios[i][1]) - 1) < 0.012)
                return ratios[i][2];
        }
        return "";
    }
    // The hole in the dim: glides between windows and modes, follows the
    // pointer exactly while you drag. With nothing to show it closes to the pointer.
    property real hx: hasTarget ? tx : Math.max(0, px)
    property real hy: hasTarget ? ty : Math.max(0, py)
    property real hw: hasTarget ? tw : 0
    property real hh: hasTarget ? th : 0
    // What a press would pull right now, or is pulling: "" when nothing
    readonly property string activeGrab: dragging ? grab : (mode === 0 && hasSel && hoverGrab !== "new" ? hoverGrab : "")
    // The corner being pulled (while drawing a new one, the one under the pointer)
    readonly property string activeCorner: {
        if (activeGrab === "new")
            return (py >= ay ? "b" : "t") + (px >= ax ? "r" : "l");
        return activeGrab.length === 2 ? activeGrab : "";
    }
    // The edges that are alive: the ones being pulled, or all four while moving
    readonly property string litEdges: activeGrab === "move" ? "tblr" : (activeGrab === "new" ? activeCorner : activeGrab)
    // The dim over what is not selected: the background with a breath of the accent
    readonly property color dimColor: Qt.alpha(Qt.tint(Matugen.background, Qt.alpha(Matugen.accent, 0.08)), 0.55 * clamp(reveal * 2, 0, 1))
    // Radius of the dial right now: curvature eases from the dome to the dial
    readonly property real dialNow: 1 / (1 / dialR + (1 / rainbowR - 1 / dialR) * fan)
    // Where the dial is turned to; glides to the chosen mode
    property real viewPos: mode
    readonly property int readoutTop: ruleY + 30
    readonly property real bodyH: readoutTop + 52 + 14 + Tokens.buttonH + foot

    Behavior on viewPos {
        // The dial glides into place and settles, with no bounce
        NumberAnimation {
            duration: Tokens.enterMs
            easing.type: Tokens.easeEnter
        }
    }
    Behavior on hx {
        enabled: shot.hasTarget && !shot.dragging
        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }
    Behavior on hy {
        enabled: shot.hasTarget && !shot.dragging
        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }
    Behavior on hw {
        enabled: shot.hasTarget && !shot.dragging
        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }
    Behavior on hh {
        enabled: shot.hasTarget && !shot.dragging
        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    Behavior on heat {
        // Wakes fast, drains slowly, like the spectrum leaving the dial
        NumberAnimation {
            duration: shot.dragging ? Tokens.fadeMs : Tokens.ambientMs * 2
            easing.type: Tokens.easeMove
        }
    }

    // Ease-out with a small overshoot for the arrival of each disc
    function backOut(t) {
        const c1 = 0.8;
        const u = t - 1;
        return 1 + (c1 + 1) * u * u * u + c1 * u * u;
    }

    function clamp(v, a, b) {
        return Math.max(a, Math.min(b, v));
    }

    // Staggered arrival: 0 until `from`, 1 at `to` (in reveal units).
    function phase(from, to) {
        return clamp((reveal - from) / (to - from), 0, 1);
    }

    // A colour round the ring of the palette (color1 to color6 and back to
    // color1) at t, 0..1. The same ramp the launcher washes its dial with.
    function ringColor(t) {
        const ramp = [Matugen.color1, Matugen.color2, Matugen.color3, Matugen.color4, Matugen.color5, Matugen.color6, Matugen.color1];
        const n = ramp.length - 1;
        const x = (((t % 1) + 1) % 1) * n;
        const i = Math.min(n - 1, Math.floor(x));
        return Qt.tint(ramp[i], Qt.alpha(ramp[i + 1], x - i));
    }
}

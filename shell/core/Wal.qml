pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The wallpaper palette, read from pywal's own colors.json (no template, no
// symlink: any pywal install provides it). Falls back to a built-in palette
// when the file is missing, so the shell starts before the first "wal -i".
// The roles below are the same ones the old Colors.qml derived.
// Named Wal, not Palette: QtQuick has its own built-in Palette type, which would
// shadow a singleton of that name.

Singleton {
    id: root

    readonly property string path: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/wal/colors.json"

    property string raw: ""
    readonly property var wal: {
        try {
            return JSON.parse(raw);
        } catch (e) {
            return null;
        }
    }

    function pick(group, key, fallback) {
        const g = wal ? wal[group] : null;
        return g && g[key] ? g[key] : fallback;
    }

    readonly property color background: pick("special", "background", "#1e1e2e")
    readonly property color foreground: pick("special", "foreground", "#cdd6f4")
    readonly property color color1: pick("colors", "color1", "#f38ba8")
    readonly property color color2: pick("colors", "color2", "#a6e3a1")
    readonly property color color3: pick("colors", "color3", "#f9e2af")
    readonly property color color4: pick("colors", "color4", "#89b4fa")
    readonly property color color5: pick("colors", "color5", "#f5c2e7")
    readonly property color color6: pick("colors", "color6", "#94e2d5")

    // Secondary text: the foreground faded into the background.
    readonly property color muted: Qt.tint(background, Qt.alpha(foreground, 0.6))
    // The one accent: of color1..color6, the most saturated one nearest mid brightness.
    readonly property color accent: pickAccent()
    readonly property color onAccent: contrast(accent, background) >= contrast(accent, foreground) ? background : foreground
    // Fixed on purpose: red must read as danger and green as success on every wallpaper.
    readonly property color critical: "#e06c75"
    readonly property color success: "#98c379"

    function lin(v) {
        return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
    }

    function lum(c) {
        return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
    }

    function contrast(a, b) {
        const x = lum(a) + 0.05;
        const y = lum(b) + 0.05;
        return Math.max(x, y) / Math.min(x, y);
    }

    function pickAccent() {
        const candidates = [color1, color2, color3, color4, color5, color6];
        let best = color4;
        let bestScore = -1;
        for (let i = 0; i < candidates.length; i++) {
            const c = candidates[i];
            const score = c.hsvSaturation * (1 - Math.abs(c.hsvValue - 0.65));
            if (score > bestScore) {
                bestScore = score;
                best = c;
            }
        }
        return best;
    }

    FileView {
        path: root.path
        watchChanges: true
        blockLoading: true
        onLoaded: root.raw = text()
        onLoadFailed: root.raw = ""
        onFileChanged: reload()
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The wallpaper palette, from matugen (Material You). `matugen image` writes
// ~/.cache/matugen/MatugenColors.qml, a list of `readonly property color name: "#hex"`
// lines; this reads those lines (no import, no symlink into the config) and turns
// the Material roles into the ones the shell uses. When the file is missing or a
// role is absent, a built-in palette (Catppuccin Mocha) stands in, so the shell
// starts before the first `matugen image`. Keep the role names in step with the
// matugen template (see MatugenColors.fallback.qml in the repo root).
// Named Matugen, not Palette: QtQuick has its own built-in Palette type.

Singleton {
    id: root

    readonly property string path: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/matugen/MatugenColors.qml"

    property string raw: ""
    // Colours being tried out (the wallpaper switcher's preview), in the file's own format;
    // they stand in for the file's until cleared or until the file is written again
    property string previewRaw: ""
    // name -> "#rrggbb", read from the file's lines
    readonly property var roles: {
        const out = {};
        const re = /property\s+color\s+(\w+)\s*:\s*"(#[0-9a-fA-F]{6,8})"/g;
        let m;
        const source = previewRaw !== "" ? previewRaw : raw;
        while ((m = re.exec(source)) !== null)
            out[m[1]] = m[2];
        return out;
    }

    function pick(name, fallback) {
        return roles[name] ?? fallback;
    }

    // Surfaces and text
    readonly property color background: pick("surface", "#1e1e2e")
    readonly property color foreground: pick("on_surface", "#cdd6f4")
    // Secondary text: Material's on-surface-variant stays readable on its own surface
    readonly property color muted: pick("on_surface_variant", "#a6adc8")
    // Opaque fills one and two steps lighter than the background
    readonly property color raised: pick("surface_container", "#313244")
    readonly property color raisedAlt: pick("surface_container_high", "#45475a")

    // The hue ramp for the rainbow rulers and charts: red, green, yellow, blue, magenta, cyan.
    // (Harmonized toward the wallpaper by matugen.)
    readonly property color color1: pick("red", "#f38ba8")
    readonly property color color2: pick("green", "#a6e3a1")
    readonly property color color3: pick("yellow", "#f9e2af")
    readonly property color color4: pick("blue", "#89b4fa")
    readonly property color color5: pick("magenta", "#f5c2e7")
    readonly property color color6: pick("cyan", "#94e2d5")

    // The wallpaper's main colour, and what is drawn on a solid fill of it
    readonly property color accent: pick("primary", "#89b4fa")
    readonly property color onAccent: pick("on_primary", "#1e1e2e")
    // Red for danger and green for success, each nudged toward the wallpaper by matugen
    readonly property color critical: pick("error", "#f38ba8")
    readonly property color success: pick("green", "#a6e3a1")

    FileView {
        path: root.path
        watchChanges: true
        blockLoading: true
        onLoaded: {
            root.raw = text();
            root.previewRaw = "";
        }
        onLoadFailed: root.raw = ""
        onFileChanged: reload()
    }
}

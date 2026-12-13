pragma Singleton
import QtQuick

// Semantic color roles, taken from the Material You palette that matugen
// generates from the current wallpaper (MatugenColors.qml, regenerated on
// every wallpaper change).
QtObject {
    id: root

    readonly property QtObject raw: MatugenColors {}

    // ---- Hue ramp ---------------------------------------------------
    // Seven hues for the rainbow ramps and charts: red, green, yellow, blue,
    // magenta, cyan, plus a neutral. The names are kept from before matugen
    // so no other file needs to change.
    readonly property color color1: raw.red
    readonly property color color2: raw.green
    readonly property color color3: raw.yellow
    readonly property color color4: raw.blue
    readonly property color color5: raw.magenta
    readonly property color color6: raw.cyan
    readonly property color color7: raw.on_surface_variant

    // ---- Semantic roles (use these) --------------------------------
    // `raised` / `raisedAlt`: opaque fills one and two steps lighter than the
    // background, for key caps, chips and wells. (Not to be confused with
    // Style.surface, the bar's glass.)
    readonly property color background: raw.surface
    readonly property color foreground: raw.on_surface
    readonly property color raised: raw.surface_container
    readonly property color raisedAlt: raw.surface_container_high
    // Secondary text. Material's on-surface-variant is built to stay readable
    // on its own surface, whatever the wallpaper.
    readonly property color muted: raw.on_surface_variant
    // The wallpaper's main colour.
    readonly property color accent: raw.primary
    // Text or icons drawn on top of a solid accent fill.
    readonly property color onAccent: raw.on_primary
    // A softened version of the accent, for resting-state icons that should
    // look tinted rather than flat gray but not as loud as the full accent
    // (which is reserved for active/selected/hover states).
    readonly property color accentMuted: Qt.tint(muted, Qt.rgba(accent.r, accent.g, accent.b, 0.45))
    // Danger and success. Both follow the wallpaper a little (matugen blends
    // them toward its hue) but stay recognisably red and green. To pin them
    // to fixed colours again, put a hex string here.
    readonly property color critical: raw.error
    readonly property color success: raw.green
}

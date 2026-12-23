pragma Singleton
import QtQuick
import Quickshell

// Design tokens (see docs/DESIGN.md). The only place sizes and colours are written down.
// Keep "pragma Singleton" first in this file and never put curly braces in the lines above it.

Singleton {
    // geometry
    readonly property int barH: 44
    readonly property int barR: 16
    readonly property int barMarginTop: 8
    readonly property int barMarginSide: 10
    readonly property int neckR: 28
    readonly property int stageR: 20
    readonly property int tabR: 14
    readonly property int tabNeckR: 14
    readonly property int stageW: 560
    readonly property int stageH: 385
    readonly property int maxStageH: 680
    readonly property int stageSlack: 40
    readonly property int chip: 24
    // The panel kit: padding round a panel, its header row, and a list row
    readonly property int panelPad: 20
    readonly property int headerH: 34
    readonly property int rowH: 44
    readonly property int rowR: 12
    readonly property int searchH: 30
    // Text buttons (components/TextButton)
    readonly property int buttonH: 32
    readonly property int buttonCompact: 28
    readonly property int buttonPad: 32

    // colour: every role follows the wallpaper palette (core/Matugen.qml)
    readonly property color surface: Qt.alpha(Matugen.background, 0.92)
    // The more solid glass of small cards and pills on a picture
    readonly property color card: Qt.alpha(Matugen.background, 0.97)
    readonly property color outline: Qt.alpha(Matugen.foreground, 0.11)
    readonly property color outlineHi: Qt.alpha(Matugen.foreground, 0.22)
    readonly property color highlight: Qt.alpha(Matugen.foreground, 0.20)
    readonly property color fill: Qt.alpha(Matugen.foreground, 0.05)
    readonly property color field: Qt.rgba(0, 0, 0, 0.28)
    readonly property color text: Matugen.foreground
    readonly property color dim: Matugen.muted
    readonly property color accent: Matugen.accent
    readonly property color onAccent: Matugen.onAccent
    readonly property color accentFill: Qt.alpha(Matugen.accent, 0.14)
    readonly property color rowFill: Qt.alpha(Matugen.accent, 0.09)
    // a light: its halo
    readonly property color ledHalo: Qt.alpha(Matugen.accent, 0.25)
    readonly property color ok: Matugen.success
    readonly property color critical: Matugen.critical
    // Something to look at, not an error (an existing file, a missing resume)
    readonly property color warn: "#e0a84a"
    readonly property color trackLine: Qt.alpha(Matugen.foreground, 0.20)
    readonly property color trackThin: Qt.alpha(Matugen.foreground, 0.12)
    readonly property color rulerOff: Qt.alpha(Matugen.foreground, 0.30)
    // the record on the media chip
    readonly property color vinyl: "#0b0b10"
    readonly property color vinylLight: "#ffffff"

    // type
    readonly property string fontFamily: "Inter"
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    readonly property int fsBody: 13
    readonly property int fsTitle: 15
    readonly property int fsMeta: 12
    readonly property int fsChip: 11
    readonly property int fsCaption: 10
    readonly property int fsPill: 12
    readonly property int fsXl: 16
    readonly property int fsHero: 22
    readonly property int fsDisplay: 34
    // The big live number of a transfer panel
    readonly property int fsHuge: 42
    // The time inside the clock's ring: big, but it must fit a stopwatch with hours
    readonly property int fsReadout: 28
    readonly property int fsReadoutSm: 20
    // Titles in a card, and the time on the bar's clock
    readonly property int fsLg: 14

    // spacing and corner scale
    readonly property int spaceXs: 4
    readonly property int spaceSm: 6
    readonly property int spaceMd: 8
    readonly property int spaceLg: 12
    readonly property int spaceXl: 16
    readonly property int radiusXs: 4
    readonly property color hoverFill: Qt.alpha(Matugen.foreground, 0.09)
    readonly property color strongFill: Qt.alpha(Matugen.foreground, 0.14)
    readonly property color well: Qt.alpha(Matugen.foreground, 0.05)
    readonly property real tintAlpha: 0.14
    readonly property real selectedAlpha: 0.20

    // motion
    // QS_REDUCE_MOTION=1 turns it off: every duration goes through ms(), and endless loops also check reduceMotion
    readonly property bool reduceMotion: Quickshell.env("QS_REDUCE_MOTION") === "1"
    function ms(duration: real): int {
        return reduceMotion ? 0 : duration;
    }
    readonly property int enterMs: ms(420)
    readonly property int exitMs: ms(260)
    readonly property int resizeMs: ms(240)
    readonly property real enterOvershoot: 0.5
    readonly property int tabEnterMs: ms(260)
    readonly property int tabExitMs: ms(180)
    readonly property real tabOvershoot: 0.2
    readonly property int baseMs: ms(200)
    readonly property int fadeMs: ms(150)
    readonly property int moveMs: ms(260)
    readonly property int pressMs: ms(100)
    readonly property int sweepMs: ms(600)
    readonly property int ambientMs: ms(800)
    readonly property int popMs: ms(340)
    readonly property int easeMove: Easing.OutCubic
    readonly property int easePress: Easing.OutQuad
    readonly property int easeEnter: Easing.OutQuint
    readonly property int easeAmbient: Easing.InOutSine
    readonly property int easeExit: Easing.InCubic
    readonly property int easePop: Easing.OutBack
}

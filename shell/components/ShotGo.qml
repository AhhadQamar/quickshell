// The one button that does the thing: Capture. Copy and Save beside it are
// quiet toggles that tint when they are on; this one is the accent itself, a
// solid pill, so there is never any doubt what Enter will do. A faint ring
// around it breathes with the dial's ring (pass `breath`).
//
//   text / glyph   as on TextButton
//   breath         0..1, the shell's slow pulse
//   enabled        false dims it and ignores clicks

import QtQuick
import qs.core
import qs.components

Rectangle {
    id: btn

    property string text: ""
    property string glyph: ""
    property real breath: 0

    readonly property bool hovered: hover.hovered

    signal clicked

    implicitHeight: Tokens.buttonH
    implicitWidth: inner.implicitWidth + Tokens.buttonPad
    radius: height / 2
    antialiasing: true
    color: hovered && enabled ? Qt.lighter(Matugen.accent, 1.12) : Matugen.accent
    opacity: enabled ? 1 : 0.4
    scale: tap.pressed ? 0.97 : 1

    Behavior on color {
        ColorAnimation {
            duration: Tokens.baseMs
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: Tokens.pressMs
            easing.type: Tokens.easePress
        }
    }

    // A breath of accent just outside the pill
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: btn.radius + 3
        color: "transparent"
        antialiasing: true
        border.width: 1
        border.color: Qt.alpha(Matugen.accent, btn.enabled ? 0.15 + 0.2 * btn.breath : 0)
    }

    EdgeLight {
        corner: btn.height / 2
    }

    Row {
        id: inner

        anchors.centerIn: parent
        spacing: Tokens.spaceSm + 2

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: btn.glyph !== ""
            text: btn.glyph
            color: Matugen.background
            font.family: Tokens.iconFont
            font.pixelSize: Tokens.fsBody
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: btn.text !== ""
            text: btn.text
            color: Matugen.background
            font.pixelSize: Tokens.fsMeta
            font.bold: true
        }
    }

    HoverHandler {
        id: hover

        cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
        id: tap

        onTapped: if (btn.enabled)
            btn.clicked()
    }
}

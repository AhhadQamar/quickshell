// A round icon button: transparent until hovered. `glyph` is a symbol from core/Icons.
import QtQuick
import qs.core

Rectangle {
    id: btn

    property string glyph: ""
    // Free text for whoever shows tooltips (read `hovered`)
    property string tip: ""
    // Tinted in the accent while switched on
    property bool on: false
    // The glyph turns red under the pointer
    property bool danger: false
    property int size: 28
    readonly property bool hovered: hover.hovered

    signal clicked

    implicitWidth: size
    implicitHeight: size
    radius: height / 2
    antialiasing: true
    scale: tap.pressed ? 0.94 : 1
    color: on ? Qt.alpha(Tokens.accent, Tokens.selectedAlpha) : (hovered ? Tokens.hoverFill : "transparent")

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

    Icon {
        anchors.centerIn: parent
        text: btn.glyph
        tint: btn.on ? Tokens.accent : (btn.danger && btn.hovered ? Tokens.critical : (btn.hovered ? Tokens.text : Tokens.dim))
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        id: tap

        onTapped: btn.clicked()
    }
}

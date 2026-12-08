// A round icon button: transparent until hovered. `glyph` is a symbol from core/Icons.
import QtQuick
import qs.core

Rectangle {
    id: btn

    property string glyph: ""
    property int size: 28
    readonly property bool hovered: hover.hovered

    signal clicked

    implicitWidth: size
    implicitHeight: size
    radius: height / 2
    antialiasing: true
    scale: tap.pressed ? 0.94 : 1
    color: hovered ? Tokens.hoverFill : "transparent"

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
        tint: btn.hovered ? Tokens.text : Tokens.dim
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

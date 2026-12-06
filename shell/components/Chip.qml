// The round button. Active = accent outline, accent fill, underline.
// What it shows is, in order of preference: a drawn `glyph` (a Component, one of the
// *Glyph files), an `icon` symbol from core/Icons, or a short `text`. The chip
// colours whatever it shows (accent when active, dim otherwise).
import QtQuick
import qs.core

Item {
    id: root

    property bool active: false
    property bool underline: active
    property bool dimmed: false
    property Component glyph: null
    property string icon: ""
    property string text: ""
    property int size: Tokens.chip
    // The colour of an active chip (the OSD turns it red past 100%)
    property color tint: Tokens.accent
    readonly property color tone: active ? tint : Tokens.dim

    signal clicked

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        opacity: root.dimmed ? 0.6 : 1
        color: root.active ? Qt.alpha(root.tint, Tokens.tintAlpha) : Tokens.fill
        border.width: 1
        border.color: root.active ? root.tint : (area.containsMouse ? Tokens.outlineHi : Tokens.outline)

        Loader {
            id: picture

            anchors.centerIn: parent
            width: 16
            height: 16
            active: root.glyph !== null
            sourceComponent: root.glyph
        }
        // The drawn picture takes its colour from the chip
        Binding {
            target: picture.item
            property: "color"
            value: root.tone
            when: picture.item !== null
        }
        Icon {
            anchors.centerIn: parent
            visible: root.glyph === null && root.icon !== ""
            text: root.icon
            tint: root.tone
        }
        Label {
            anchors.centerIn: parent
            visible: root.glyph === null && root.icon === ""
            text: root.text
            font.pixelSize: Tokens.fsChip
            color: root.tone
        }
    }

    Rectangle {
        visible: root.underline
        width: 12
        height: 2
        radius: 1
        color: root.tint
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height + 2
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}

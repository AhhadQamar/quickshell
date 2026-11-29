// The round bar button. Active = accent outline, accent fill, underline.
import QtQuick
import qs.core

Item {
    id: root

    property bool active: false
    property bool underline: active
    property bool dimmed: false
    property string icon: ""
    property string text: ""
    property int size: Tokens.chip

    signal clicked

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        opacity: root.dimmed ? 0.6 : 1
        color: root.active ? Tokens.accentFill : Tokens.fill
        border.width: 1
        border.color: root.active ? Tokens.accent : (area.containsMouse ? Tokens.outlineHi : Tokens.outline)

        Glyph {
            anchors.centerIn: parent
            visible: root.icon !== ""
            text: root.icon
            tint: root.active ? Tokens.accent : Tokens.dim
        }
        Label {
            anchors.centerIn: parent
            visible: root.icon === ""
            text: root.text
            font.pixelSize: Tokens.fsChip
            color: root.active ? Tokens.accent : Tokens.dim
        }
    }

    Rectangle {
        visible: root.underline
        width: 12
        height: 2
        radius: 1
        color: Tokens.accent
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

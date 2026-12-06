// A small rounded plate that says what an entry is: an icon for text, a link, a path or a
// secret; the picture itself for an image (its thumbnail); a swatch for a colour.
import QtQuick
import qs.core

Item {
    id: root

    property string kind: "text"
    // An image's thumbnail, as a url; empty until it is ready
    property string thumb: ""
    // For a colour: the colour, as text
    property string swatch: ""
    property int size: 30
    // Lit in the accent (the entry the cursor is on)
    property bool lit: false

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        radius: root.size * 0.28
        color: root.kind === "color" ? root.swatch : Tokens.fill
        border.width: 1
        border.color: root.lit ? Tokens.accent : Tokens.outline

        Behavior on border.color {
            ColorAnimation {
                duration: Tokens.fadeMs
            }
        }
    }

    Image {
        anchors.fill: parent
        anchors.margins: 3
        visible: root.kind === "image" && root.thumb !== ""
        source: root.kind === "image" ? root.thumb : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        sourceSize.width: root.size * 2
        sourceSize.height: root.size * 2
    }

    Icon {
        anchors.centerIn: parent
        visible: root.kind !== "color" && !(root.kind === "image" && root.thumb !== "")
        tint: root.lit ? Tokens.accent : Tokens.dim
        font.pixelSize: Math.round(root.size * 0.52)
        text: ({
                "link": Icons.link,
                "path": Icons.folder,
                "image": Icons.image,
                "secret": Icons.lock
            })[root.kind] ?? Icons.file
    }
}

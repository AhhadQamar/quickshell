// An entry shown in full: text you can scroll, an image to fit, a colour as a swatch, a link
// as its host and the rest, a secret as dots until it is asked for. It is given plain
// strings, so it does not know where an entry came from.
import QtQuick
import QtQuick.Layouts
import qs.core

Item {
    id: root

    property string kind: "text"
    // The whole text (or its first line while it loads)
    property string text: ""
    // An image's picture, as a url
    property string image: ""
    // A secret is dots while this is false
    property bool revealed: false
    // For a colour: other ways to write it, shown under the swatch
    property var notations: []
    readonly property string host: (/^[a-z]+:\/\/([^\/?#]+)/i.exec(text) ?? ["", ""])[1]

    // The frame every kind sits in
    Rectangle {
        anchors.fill: parent
        radius: Tokens.rowR
        color: Tokens.field
        border.width: 1
        border.color: Tokens.outline
    }

    // An image
    Image {
        anchors.fill: parent
        anchors.margins: 8
        visible: root.kind === "image"
        source: root.kind === "image" ? root.image : ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
    }
    Label {
        anchors.centerIn: parent
        visible: root.kind === "image" && root.image === ""
        text: "Loading…"
        color: Tokens.dim
    }

    // A colour
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        visible: root.kind === "color"
        spacing: Tokens.spaceMd

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Tokens.rowR - 4
            color: root.kind === "color" ? root.text.trim() : "transparent"
            border.width: 1
            border.color: Tokens.outlineHi
        }
        Label {
            text: root.text.trim()
            font.family: Tokens.iconFont
            font.pixelSize: Tokens.fsTitle
        }
        Label {
            Layout.fillWidth: true
            text: root.notations.join("   ·   ")
            color: Tokens.dim
            font.family: Tokens.iconFont
            font.pixelSize: Tokens.fsMeta
            elide: Text.ElideRight
        }
    }

    // A link: the site large, the rest of it under
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        visible: root.kind === "link"
        spacing: Tokens.spaceMd

        Label {
            Layout.fillWidth: true
            text: root.host
            elide: Text.ElideRight
            color: Tokens.accent
            font.pixelSize: Tokens.fsHero
            font.weight: Font.DemiBold
        }
        Label {
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: root.text.trim()
            wrapMode: Text.WrapAnywhere
            elide: Text.ElideRight
            color: Tokens.dim
            font.family: Tokens.iconFont
            font.pixelSize: Tokens.fsMeta
        }
    }

    // Everything else is text; a secret is dots until it is shown
    Flickable {
        anchors.fill: parent
        anchors.margins: 12
        visible: root.kind !== "image" && root.kind !== "color" && root.kind !== "link"
        clip: true
        contentWidth: width
        contentHeight: body.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        Label {
            id: body

            width: parent.width
            text: root.kind === "secret" && !root.revealed ? "••••••••••••••••\n\nCtrl+E shows it" : root.text
            wrapMode: Text.WrapAnywhere
            color: root.kind === "secret" && !root.revealed ? Tokens.dim : Tokens.text
            font.family: Tokens.iconFont
            font.pixelSize: Tokens.fsMeta
        }
    }
}

// The build or switch output, one line to a row, following the end while it grows.
import QtQuick
import qs.core

ListView {
    id: root

    property var lines: []
    property string empty: "Nothing has run yet."

    model: lines
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    onCountChanged: Qt.callLater(positionViewAtEnd)

    delegate: Label {
        required property string modelData

        width: root.width
        text: modelData
        elide: Text.ElideRight
        font.family: "monospace"
        font.pixelSize: Tokens.fsMeta
        color: modelData.startsWith("==>") ? Tokens.accent : /^\s*error\b/.test(modelData) ? Tokens.critical : /^\s*warning\b/.test(modelData) ? Tokens.warn : Qt.alpha(Tokens.text, 0.8)
    }

    Label {
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        visible: root.count === 0
        text: root.empty
        color: Tokens.dim
    }
}

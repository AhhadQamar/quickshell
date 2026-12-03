// What an app offers besides starting ("New private window"): quiet lines of text that
// light up under the pointer. `model` is a list of things that have a `name`; a click says
// which one through `triggered`.
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property var model: []

    signal triggered(var action)

    spacing: Tokens.spaceSm

    Repeater {
        model: root.model

        Label {
            id: line

            required property var modelData

            Layout.fillWidth: true
            text: "›  " + modelData.name
            elide: Text.ElideRight
            color: hover.hovered ? Tokens.text : Tokens.dim
            font.pixelSize: Tokens.fsMeta

            HoverHandler {
                id: hover

                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: root.triggered(line.modelData)
            }
        }
    }
}

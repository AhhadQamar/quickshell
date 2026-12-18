// The updater's one list: rows of a title, a quiet detail beside it and a small tag at the end.
//   rows: [{ title, detail, tag, tone: "" | "ok" | "bad" }]
// The owner moves `cursor`; a click says which row through `picked`.
import QtQuick
import QtQuick.Layouts
import qs.core

SelectList {
    id: root

    property var rows: []
    property color tint: Tokens.accent

    signal picked(int index)

    model: rows
    rowHeight: 36
    highlight: WashHighlight {
        tint: root.tint
    }

    delegate: PanelRow {
        id: row

        required property var modelData

        onClicked: root.picked(index)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Tokens.spaceLg
            anchors.rightMargin: Tokens.spaceLg
            spacing: Tokens.spaceMd

            // A pending update, marked as it is on the ruler
            Rectangle {
                visible: row.modelData.dot === true
                Layout.preferredWidth: 6
                Layout.preferredHeight: 6
                radius: 3
                color: Tokens.accent
            }
            Label {
                Layout.fillWidth: true
                text: row.modelData.title
                elide: Text.ElideRight
            }
            Label {
                visible: text !== ""
                text: row.modelData.detail ?? ""
                color: Tokens.dim
                font.pixelSize: Tokens.fsMeta
            }
            Tag {
                visible: (row.modelData.tag ?? "") !== ""
                text: row.modelData.tag ?? ""
                color: row.modelData.tone === "ok" ? Qt.alpha(Tokens.ok, 0.16) : (row.modelData.tone === "bad" ? Qt.alpha(Tokens.critical, 0.16) : Tokens.fill)
            }
        }
    }
}

// The two panes of the music library, as the clipboard has them: on the left the list, with a
// heading where a group starts; on the right the chosen row in full (MusicDetail, put inside
// this item). It is told what each row says and under which heading it goes.
//   items     the rows, of any shape
//   headings  one string per row ("" = none)
//   describe  (item) => { title, sub, meta, cover, playing, openable }
import QtQuick
import QtQuick.Layouts
import qs.core

Item {
    id: root

    property var items: []
    property var headings: []
    property var describe: null
    property int cursor: 0
    property real reveal: 1
    property string empty: ""
    // The song's sound is running (the bars move only then)
    property bool live: false
    // Where you are when you have stepped into something, "" at the top of a list
    property string inside: ""
    default property alias detail: right.data

    signal hovered(int index)
    signal clicked(int index)
    signal opened(int index)
    signal back
    signal playAll

    // New rows put the view's own selection back at the top: bind it again
    function show(): void {
        list.currentIndex = Qt.binding(() => list.cursor);
        list.positionViewAtIndex(root.cursor, ListView.Contain);
    }

    function fill(): void {
        rows.clear();
        for (let i = 0; i < items.length; i++)
            rows.append({
                "heading": headings[i] ?? ""
            });
        Qt.callLater(root.show);
    }

    implicitHeight: 380
    onItemsChanged: fill()
    onHeadingsChanged: fill()
    onCursorChanged: list.positionViewAtIndex(cursor, ListView.Contain)
    Component.onCompleted: fill()

    ListModel {
        id: rows
    }

    // The list's well
    Rectangle {
        id: well

        width: 324
        height: parent.height
        radius: Tokens.rowR
        color: Tokens.well
        border.width: 1
        border.color: Tokens.outline

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Tokens.spaceSm
            spacing: Tokens.spaceSm

            RowLayout {
                Layout.fillWidth: true
                Layout.margins: Tokens.spaceXs
                visible: root.inside !== ""
                spacing: Tokens.spaceMd

                Chip {
                    size: 24
                    text: "‹"
                    onClicked: root.back()
                }
                Label {
                    Layout.fillWidth: true
                    text: root.inside
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Pill {
                    text: "Play all"
                    active: true
                    onClicked: root.playAll()
                }
            }
            SelectList {
                id: list

                Layout.fillWidth: true
                Layout.fillHeight: true
                rowHeight: 50
                model: rows
                cursor: root.cursor
                reveal: root.reveal
                empty: root.empty
                onHoverIndex: index => root.hovered(index)
                highlight: WashHighlight {}
                // Keeps a heading in view above its first row
                preferredHighlightBegin: 24

                section.property: "heading"
                section.delegate: Item {
                    required property string section

                    width: ListView.view.width
                    height: section === "" ? 0 : 24
                    visible: section !== ""

                    Caption {
                        x: Tokens.spaceMd
                        width: parent.width - 2 * Tokens.spaceMd
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: parent.section
                    }
                }

                delegate: PanelRow {
                    id: row

                    readonly property var says: row.index >= 0 && row.index < root.items.length ? root.describe(root.items[row.index]) : null

                    onClicked: root.clicked(row.index)

                    MusicRow {
                        anchors.fill: parent
                        lit: row.current
                        title: row.says?.title ?? ""
                        sub: row.says?.sub ?? ""
                        meta: row.says?.meta ?? ""
                        cover: row.says?.cover ?? ""
                        playing: row.says?.playing ?? false
                        openable: row.says?.openable ?? false
                        live: root.live
                        onOpened: root.opened(row.index)
                    }
                }
            }
        }
    }

    // The chosen row's well
    Rectangle {
        anchors.left: well.right
        anchors.leftMargin: Tokens.spaceMd
        anchors.right: parent.right
        height: parent.height
        radius: Tokens.rowR
        color: Tokens.well
        border.width: 1
        border.color: Tokens.outline

        Item {
            id: right

            anchors.fill: parent
            anchors.margins: Tokens.spaceLg
        }
    }
}

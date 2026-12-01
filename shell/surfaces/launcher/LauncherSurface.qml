// The launcher: type to search the installed apps, or type a sum. Up and down move,
// Enter starts the app (or copies the answer), Esc clears the search and then closes.
//
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int rowH: 44
    readonly property int maxRows: 6
    readonly property var list: Apps.results
    readonly property int shown: Math.min(list.length, maxRows)
    property bool showHelp: false
    // The app the keyboard is on
    property int cursor: 0
    // The first row drawn: the list scrolls when the cursor leaves the window
    property int firstRow: 0

    readonly property var shortcuts: [
        {
            "k": ["↑", "↓"],
            "d": "Choose an app"
        },
        {
            "k": ["↵"],
            "d": "Start it, or copy a sum's answer"
        },
        {
            "k": ["Tab"],
            "d": "Next app"
        },
        {
            "k": ["Esc"],
            "d": "Clear the search, then close"
        }
    ]

    focusItem: search.field
    title: "Launcher"
    modal: true
    preferredWidth: Tokens.stageW
    preferredHeight: showHelp ? 250 : 20 + Tokens.searchH + 12 + (Apps.calcResult !== "" ? 52 : 0) + Math.max(shown, 1) * (rowH + 2) + 22

    function move(step: int): void {
        if (list.length === 0)
            return;
        cursor = (cursor + step + list.length) % list.length;
        if (cursor < firstRow)
            firstRow = cursor;
        else if (cursor >= firstRow + maxRows)
            firstRow = cursor - maxRows + 1;
    }

    onListChanged: {
        cursor = 0;
        firstRow = 0;
    }

    Component.onCompleted: {
        Apps.query = "";
        console.log("Launcher: " + list.length + " apps in the list, " + shown + " rows, stage " + preferredWidth + "x" + preferredHeight);
    }

    // Opening on a stale query would be confusing: every open starts empty
    Component.onDestruction: Apps.query = ""

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        anchors.topMargin: 20
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceLg

            SearchPill {
                id: search

                Layout.fillWidth: true
                placeholder: "Search apps, or type a sum"
                onTextChanged: Apps.query = text

                onKeyPressed: event => {
                    if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                        root.move(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
                        root.move(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        Apps.activate(root.list[root.cursor]);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        if (search.text !== "")
                            search.text = "";
                        else
                            root.closeRequested();
                        event.accepted = true;
                    }
                }
            }
            Chip {
                size: 26
                text: "?"
                active: root.showHelp
                onClicked: root.showHelp = !root.showHelp
            }
        }

        ShortcutSheet {
            visible: root.showHelp
            Layout.topMargin: Tokens.spaceXl
            shortcuts: root.shortcuts
        }

        // A sum: the answer, big, with what Enter does with it
        RowLayout {
            visible: !root.showHelp && Apps.calcResult !== ""
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceLg
            Layout.preferredHeight: 40
            spacing: Tokens.spaceLg

            Label {
                text: "= " + Apps.calcResult
                font.pixelSize: Tokens.fsHero
                font.weight: Font.DemiBold
                color: Tokens.accent
            }
            Item {
                Layout.fillWidth: true
            }
            Caption {
                text: "Enter copies"
            }
        }

        ColumnLayout {
            visible: !root.showHelp
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceLg
            spacing: 2

            Repeater {
                model: root.shown

                delegate: Rectangle {
                    id: row

                    required property int index
                    readonly property var entry: root.list[root.firstRow + index]
                    readonly property bool current: root.firstRow + index === root.cursor

                    Layout.fillWidth: true
                    Layout.preferredHeight: root.rowH
                    radius: Tokens.rowR
                    color: current ? Tokens.rowFill : (area.containsMouse ? Tokens.hoverFill : "transparent")
                    border.width: 1
                    border.color: current ? Tokens.accent : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        IconImage {
                            implicitSize: 26
                            source: Apps.iconFor(row.entry)
                        }
                        Label {
                            Layout.fillWidth: true
                            text: row.entry ? row.entry.name : ""
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                        Label {
                            Layout.maximumWidth: 180
                            text: row.entry ? (row.entry.genericName || "") : ""
                            elide: Text.ElideRight
                            color: Tokens.dim
                            font.pixelSize: Tokens.fsMeta
                        }
                    }

                    MouseArea {
                        id: area

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.cursor = root.firstRow + row.index
                        onClicked: Apps.launch(row.entry)
                    }
                }
            }

            Label {
                visible: root.list.length === 0 && Apps.calcResult === ""
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Tokens.spaceMd
                text: "Nothing matches"
                color: Tokens.dim
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}

// The launcher: type to search the installed apps, or type a sum. Up and down move,
// Enter starts the app (or copies the answer), Esc clears the search and then closes.
//
// The list area has a fixed height (six rows) so the panel does not grow and shrink
// with every letter typed; the list scrolls inside it. Shortcuts are not printed
// here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int maxRows: 6
    readonly property int bodyH: maxRows * (Tokens.rowH + 2)
    readonly property var list: Apps.results
    readonly property bool calc: Apps.calcResult !== ""
    property bool showHelp: false
    // The app the keyboard is on
    property int cursor: 0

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
    preferredHeight: Tokens.panelPad * 2 + Tokens.searchH + Tokens.spaceLg + (calc ? 48 : 0) + bodyH

    function move(step: int): void {
        if (list.length === 0)
            return;
        cursor = (cursor + step + list.length) % list.length;
    }

    onListChanged: cursor = 0

    Component.onCompleted: Apps.query = ""
    // Opening on a stale query would be confusing: every open starts empty
    Component.onDestruction: Apps.query = ""

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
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

        // A sum: the answer, big, with what Enter does with it
        RowLayout {
            visible: root.calc && !root.showHelp
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceLg
            Layout.preferredHeight: 36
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

        // The list and the shortcut sheet lie on top of each other and cross-fade, so
        // the panel never changes size when the sheet opens
        Item {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceLg
            Layout.preferredHeight: root.bodyH

            SelectList {
                anchors.fill: parent
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01
                model: root.list
                cursor: root.cursor
                reveal: root.reveal
                empty: root.calc ? "" : "Nothing matches"
                onHoverIndex: index => root.cursor = index

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                delegate: PanelRow {
                    required property var modelData

                    onClicked: Apps.launch(modelData)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Tokens.spaceLg
                        anchors.rightMargin: Tokens.spaceLg
                        spacing: Tokens.spaceLg

                        IconImage {
                            implicitSize: 28
                            source: Apps.iconFor(modelData)
                        }
                        Label {
                            Layout.fillWidth: true
                            text: modelData.name
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                        Label {
                            Layout.maximumWidth: 180
                            text: modelData.genericName || ""
                            elide: Text.ElideRight
                            color: Tokens.dim
                            font.pixelSize: Tokens.fsMeta
                        }
                    }
                }
            }

            ShortcutSheet {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.topMargin: Tokens.spaceMd
                opacity: root.showHelp ? 1 : 0
                visible: opacity > 0.01
                shortcuts: root.shortcuts

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }
        }
    }
}

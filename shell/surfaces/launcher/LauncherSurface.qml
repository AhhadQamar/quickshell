// The launcher: type to search the installed apps, or type a sum. Up and down move,
// Enter starts the app (or copies the answer), Alt+1..9 starts a row at once, Esc clears
// the search and then closes.
//
// Above the search field a ruler (the bar's own, laid flat) shows how far the search has
// narrowed the list: the lit part is the share of apps that still match, the needle is the
// row the keyboard is on. An LED in the field flicks on every key. On the left the list,
// the letters the search matched picked out in the accent; on the right the app the
// keyboard is on: its icon on a glowing plate, facts, description, a usage ruler (how
// often you start it, against your favourite) and any extra actions the app offers. A
// sum's answer takes that side over. The card slides and fades when the selection changes.
//
// The body has a fixed height, so the panel does not grow and shrink with every letter
// typed; the list scrolls inside it. Shortcuts are not printed here; the "?" chip shows
// them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int maxRows: 7
    readonly property int rowH: 40
    readonly property int listW: 320
    readonly property int cardW: 264
    readonly property int bodyH: maxRows * (rowH + 2)
    readonly property var list: Apps.results
    readonly property bool calc: Apps.calcResult !== ""
    property bool showHelp: false
    // The app the keyboard is on
    property int cursor: 0

    readonly property var current: list.length > 0 && cursor >= 0 && cursor < list.length ? list[cursor] : null
    // The share of all apps that match the search (1 = no search), and where the needle
    // stands on the ruler above the field
    readonly property real share: Apps.query.trim() === "" || calc ? 1 : Math.max(0.05, list.length / Math.max(1, Apps.apps.length))
    readonly property string countText: calc ? "" : (Apps.query.trim() === "" ? Apps.apps.length + " apps" : list.length + " / " + Apps.apps.length)
    // The card arrives a little after the panel has opened
    readonly property real cardIn: Math.max(0, Math.min(1, (reveal - 0.3) / 0.4))

    readonly property var shortcuts: [
        {
            "k": ["↑", "↓"],
            "d": "Choose an app (also Ctrl+N, Ctrl+P)"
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
            "k": ["Alt", "1–9"],
            "d": "Start that row at once"
        },
        {
            "k": ["PgUp", "PgDn"],
            "d": "A page at a time"
        },
        {
            "k": ["Esc"],
            "d": "Clear the search, then close"
        }
    ]

    focusItem: search.field
    title: "Launcher"
    modal: true
    preferredWidth: Tokens.panelPad * 2 + listW + Tokens.spaceXl * 2 + 1 + cardW
    preferredHeight: Tokens.panelPad * 2 + ruler.implicitHeight + Tokens.spaceMd + Tokens.searchH + Tokens.spaceLg + bodyH

    function move(step: int): void {
        if (list.length === 0)
            return;
        cursor = (cursor + step + list.length) % list.length;
    }

    // The line under the name: what kind of app it is
    function metaOf(entry): string {
        if (!entry)
            return "";
        const parts = [];
        if (entry.genericName)
            parts.push(entry.genericName);
        if (entry.runInTerminal)
            parts.push("Runs in a terminal");
        return parts.join("  ·  ");
    }

    // A page (as many rows as show at once) up or down; it stops at the ends
    function page(dir: int): void {
        if (list.length === 0)
            return;
        cursor = Math.max(0, Math.min(list.length - 1, cursor + dir * maxRows));
    }

    // Alt+1..9
    function launchNth(i: int): void {
        if (!calc && i >= 0 && i < list.length)
            Apps.launch(list[i]);
    }

    onListChanged: cursor = 0
    // A new app (or a sum) on the card: it slides and fades in, the icon pops
    onCurrentChanged: swap.restart()
    onCalcChanged: swap.restart()

    Component.onCompleted: Apps.query = ""
    // Opening on a stale query would be confusing: every open starts empty
    Component.onDestruction: Apps.query = ""

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
        spacing: 0

        // How far the search has narrowed the list, and which row the keyboard is on
        BarRuler {
            id: ruler

            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spaceMd
            flat: true
            inset: 0
            fillX: root.share < 1 ? width * root.share : -1
            markX: root.list.length > 0 && !root.calc ? width * root.share * (root.cursor + 0.5) / root.list.length : 0
            markOpacity: root.list.length > 0 && !root.calc ? 1 : 0

            Behavior on fillX {
                NumberAnimation {
                    duration: Tokens.moveMs
                    easing.type: Tokens.easeMove
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceLg

            SearchPill {
                id: search

                Layout.fillWidth: true
                led: true
                trailing: root.countText
                placeholder: "Search apps, or type a sum"
                onTextChanged: Apps.query = text

                onKeyPressed: event => {
                    const ctrl = event.modifiers & Qt.ControlModifier;
                    const alt = event.modifiers & Qt.AltModifier;
                    if (alt && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                        root.launchNth(event.key - Qt.Key_1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || (ctrl && event.key === Qt.Key_N)) {
                        root.move(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && event.key === Qt.Key_P)) {
                        root.move(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
                        root.page(event.key === Qt.Key_PageDown ? 1 : -1);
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

        // The two panes and the shortcut sheet: the sheet lies over the panes and they
        // cross-fade, so the panel never changes size when it opens
        Item {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceLg
            Layout.preferredHeight: root.bodyH

            Item {
                anchors.fill: parent
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                SelectList {
                    id: results

                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: root.listW
                    visible: !root.calc
                    rowHeight: root.rowH
                    model: root.list
                    cursor: root.cursor
                    reveal: root.reveal
                    onHoverIndex: index => root.cursor = index

                    highlight: WashHighlight {}

                    delegate: PanelRow {
                        id: row

                        required property var modelData

                        onClicked: Apps.launch(modelData)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Tokens.spaceLg
                            anchors.rightMargin: Tokens.spaceMd
                            spacing: Tokens.spaceLg

                            IconImage {
                                implicitSize: 26
                                source: Apps.iconFor(row.modelData)
                            }
                            // The names not under the highlight sit a little back
                            Label {
                                Layout.fillWidth: true
                                textFormat: Text.StyledText
                                text: Apps.highlight(row.modelData.name, String(Tokens.accent))
                                elide: Text.ElideRight
                                color: row.current ? Tokens.text : Qt.alpha(Tokens.text, 0.8)

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Tokens.fadeMs
                                    }
                                }
                            }
                            // The key that starts this row; Enter on the chosen one
                            KeyCap {
                                visible: row.index < 9
                                label: row.current ? "↵" : "⌥" + (row.index + 1)
                                opacity: row.current ? 1 : 0.4

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Tokens.fadeMs
                                    }
                                }
                            }
                        }
                    }
                }

                // A sum takes both panes: the question small, the answer large
                AnswerBlock {
                    anchors.fill: parent
                    anchors.topMargin: Tokens.spaceXs
                    anchors.leftMargin: Tokens.spaceSm
                    visible: root.calc
                    opacity: root.cardIn
                    kicker: "Calculator"
                    question: Apps.query.trim()
                    answer: "= " + Apps.calcResult
                    hint: "↵  Copy the answer"
                }

                // The one line that divides the panes
                Rectangle {
                    id: divider

                    anchors.left: results.right
                    anchors.leftMargin: Tokens.spaceXl
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.topMargin: Tokens.spaceXs
                    anchors.bottomMargin: Tokens.spaceXs
                    width: 1
                    color: Tokens.outline
                    visible: !root.calc
                    opacity: root.cardIn
                }

                // What the keyboard is on
                Item {
                    id: card

                    anchors.left: divider.right
                    anchors.leftMargin: Tokens.spaceXl
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    visible: !root.calc
                    opacity: root.cardIn

                    Item {
                        id: cardBody

                        anchors.fill: parent
                        anchors.topMargin: Tokens.spaceXs
                        transform: Translate {
                            id: cardShift
                        }

                        // An app
                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.bottom: hint.top
                            anchors.bottomMargin: Tokens.spaceLg
                            visible: root.current !== null && !root.calc
                            spacing: Tokens.spaceLg

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: Tokens.spaceSm
                                spacing: Tokens.spaceXl

                                IconPlate {
                                    id: plate

                                    source: Apps.iconFor(root.current)
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: Tokens.spaceXs

                                    Label {
                                        Layout.fillWidth: true
                                        text: root.current ? root.current.name : ""
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                        font.pixelSize: Tokens.fsHero
                                        font.weight: Font.DemiBold
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: root.metaOf(root.current)
                                        elide: Text.ElideRight
                                        color: Tokens.dim
                                        font.pixelSize: Tokens.fsChip
                                    }
                                }
                            }
                            Label {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: root.current ? (root.current.comment || "") : ""
                                wrapMode: Text.WordWrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                                color: Tokens.dim
                                font.pixelSize: Tokens.fsMeta
                            }
                            // What kind of app it is
                            Flow {
                                Layout.fillWidth: true
                                spacing: Tokens.spaceSm

                                Repeater {
                                    model: Apps.tagsOf(root.current)

                                    Tag {
                                        required property string modelData

                                        text: modelData
                                    }
                                }
                            }
                            Item {
                                Layout.fillHeight: true
                            }

                            // What the app offers besides starting: quiet text, lit under the pointer
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Tokens.spaceSm

                                Repeater {
                                    model: Apps.actionsOf(root.current)

                                    Label {
                                        id: act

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
                                            onTapped: Apps.launchAction(act.modelData)
                                        }
                                    }
                                }
                            }
                        }

                        // What Enter does
                        Caption {
                            id: hint

                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            visible: root.current !== null
                            text: root.current && root.current.runInTerminal ? "↵  Open in a terminal" : "↵  Open"
                        }

                        // Nothing to show
                        Label {
                            anchors.centerIn: parent
                            visible: root.current === null
                            // With no apps at all (the desktop entries did not load) say so,
                            // rather than blaming the search
                            text: Apps.apps.length === 0 ? "No apps found" : "Nothing matches"
                            color: Tokens.dim
                        }
                    }

                    ParallelAnimation {
                        id: swap

                        NumberAnimation {
                            target: cardBody
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: Tokens.baseMs
                            easing.type: Tokens.easeMove
                        }
                        NumberAnimation {
                            target: cardShift
                            property: "y"
                            from: 6
                            to: 0
                            duration: Tokens.moveMs
                            easing.type: Tokens.easeMove
                        }
                        NumberAnimation {
                            target: plate
                            property: "scale"
                            from: 0.9
                            to: 1
                            duration: Tokens.popMs
                            easing.type: Tokens.easePop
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

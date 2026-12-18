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
    readonly property var list: Apps.rows
    readonly property bool calc: Apps.calcResult !== ""
    property bool showHelp: false
    // The app the keyboard is on
    property int cursor: 0

    // The chosen row is the "search the web" one, a package (or the index row), or an app
    readonly property bool isWeb: current !== null && current.web === true
    readonly property bool isPkg: current !== null && (current.pkg === true || current.index === true)
    readonly property bool isApp: current !== null && !isWeb && !isPkg
    readonly property var current: list.length > 0 && cursor >= 0 && cursor < list.length ? list[cursor] : null
    // The card arrives a little after the panel has opened
    readonly property real cardIn: Math.max(0, Math.min(1, (reveal - 0.3) / 0.4))

    readonly property var shortcuts: [
        {
            "k": ["↑", "↓"],
            "d": "Choose an app"
        },
        {
            "k": ["↵"],
            "d": "Start it (or go to its window), copy a sum, search the web, try a package"
        },
        {
            "k": ["⌃", "↵"],
            "d": "Start another window of an app that is open"
        },
        {
            "k": ["⇧", "↵"],
            "d": "Run what you typed, or copy a package's name"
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
            "k": ["?"],
            "d": "On an empty search: this sheet"
        },
        {
            "k": ["Esc"],
            "d": "Close this sheet, clear the search, then close"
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
    onCurrentChanged: {
        swap.restart();
        Pkgs.select(current && current.pkg ? current.attr : "");
    }
    onCalcChanged: swap.restart()

    // Every open starts empty (a stale query would be confusing), or with the text the bind
    // asked for ("pkg ")
    Component.onCompleted: {
        Apps.query = "";
        search.text = Apps.takeSeed();
    }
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
            fillX: Apps.share < 1 ? width * Apps.share : -1
            markX: root.list.length > 0 && !root.calc ? width * Apps.share * (root.cursor + 0.5) / root.list.length : 0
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
                trailing: Apps.countText
                placeholder: "Search apps, type a sum, or “pkg” and a package"
                onTextChanged: Apps.query = text

                onKeyPressed: event => {
                    const intent = Nav.read(event, true);
                    const alt = event.modifiers & Qt.AltModifier;
                    const ctrl = event.modifiers & Qt.ControlModifier;
                    if (event.text === "?" && (search.text === "" || root.showHelp)) {
                        root.showHelp = !root.showHelp;
                        event.accepted = true;
                    } else if (root.showHelp && event.key !== Qt.Key_Escape) {
                        // The sheet is up: only "?" and Esc do anything
                        event.accepted = true;
                    } else if (alt && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                        root.launchNth(event.key - Qt.Key_1);
                        event.accepted = true;
                    } else if (intent === "down" || intent === "next") {
                        root.move(1);
                        event.accepted = true;
                    } else if (intent === "up" || intent === "prev") {
                        root.move(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
                        root.page(event.key === Qt.Key_PageDown ? 1 : -1);
                        event.accepted = true;
                    } else if (ctrl && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                        // On a package: run its program (nix run)
                        Apps.activate(root.list[root.cursor], false, true);
                        event.accepted = true;
                    } else if (intent === "accept") {
                        Apps.activate(root.list[root.cursor], event.modifiers & Qt.ShiftModifier, false);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        if (root.showHelp)
                            root.showHelp = false;
                        else if (search.text !== "")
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

                    delegate: AppRow {
                        required property var modelData

                        icon: Apps.iconFor(modelData)
                        kind: Apps.kindOf(modelData)
                        detail: Apps.detailOf(modelData)
                        markup: Apps.markupOf(modelData, String(Tokens.accent))
                        running: Apps.runningOf(modelData) > 0
                        onClicked: Apps.launch(modelData)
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
                FadeRule {
                    id: divider

                    anchors.left: results.right
                    anchors.leftMargin: Tokens.spaceXl
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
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
                            visible: root.isApp && !root.calc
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
                                        font.letterSpacing: -0.2
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: Apps.metaOf(root.current)
                                        elide: Text.ElideRight
                                        color: Tokens.dim
                                        font.pixelSize: Tokens.fsChip
                                    }
                                }
                            }
                            Label {
                                id: descr

                                Layout.fillWidth: true
                                visible: text !== ""
                                text: root.current ? (root.current.comment || "") : ""
                                // A whole number of pixels: a fractional line height puts
                                // everything below it on a fractional row
                                lineHeight: Math.round(font.pixelSize * 1.35)
                                lineHeightMode: Text.FixedHeight
                                wrapMode: Text.WordWrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                                color: Tokens.dim
                                font.pixelSize: Tokens.fsMeta
                            }
                            // What kind of app it is
                            Flow {
                                id: tags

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

                            // What the app offers besides starting
                            ActionList {
                                id: acts

                                Layout.fillWidth: true
                                model: Apps.actionsOf(root.current)
                                onTriggered: action => Apps.launchAction(action)
                            }
                        }

                        // What Enter does
                        Caption {
                            id: hint

                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            visible: root.isApp
                            text: root.current && Apps.runningOf(root.current) > 0 ? "↵  Switch to it    ⌃↵  New window" : (root.current && root.current.runInTerminal ? "↵  Open in a terminal" : "↵  Open")
                        }

                        // Why the list is empty: no apps at all (the desktop entries did not load,
                        // which is not the search's fault), or no package matched
                        Label {
                            anchors.centerIn: parent
                            visible: root.current === null && Apps.emptyNote !== ""
                            text: Apps.emptyNote
                            color: Tokens.dim
                        }

                        // A package, or the package index
                        PackageBlock {
                            anchors.fill: parent
                            visible: root.isPkg
                            card: Pkgs.card
                            onTriggered: action => Apps.actOnCard(action)
                        }

                        // The search found no app: the row above searches the web. Say what Enter
                        // does, and what Shift+Enter does instead.
                        FallbackBlock {
                            anchors.fill: parent
                            visible: root.isWeb
                            kicker: "No app found"
                            question: Apps.query.trim()
                            primary: "↵  Search the web in your browser"
                            secondary: "⇧↵  Run it as a command instead"
                            onPrimaryClicked: Apps.activate(null, false)
                            onSecondaryClicked: Apps.activate(null, true)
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
                        // The description, the tags and the actions follow the icon and title
                        LateFade {
                            target: descr
                            delay: 60
                        }
                        LateFade {
                            target: tags
                            delay: 90
                        }
                        LateFade {
                            target: acts
                            delay: 120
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

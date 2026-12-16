// The notification centre: the log, newest first and grouped by app, with a button to
// clear it and one for do not disturb. One notification is chosen (arrow keys, or the
// pointer moving over it): Delete or X dismisses it (with Shift, its app's whole group),
// Enter does its main action, Y copies the code in it, O opens its link, Z snoozes it for
// an hour. Each card also has a close button, and a middle click dismisses it. Opening
// the centre marks everything read (the server does that).
//
// The ruler under the header lights the share of the log that is new, and its needle
// follows the scroll. The panel is as tall as its notifications (up to a limit) and a
// dismissed one folds away.
//
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    // Snoozed entries stay out of the list until they wake
    readonly property var entries: NotificationServer.history.filter(n => !(n.snoozeUntil > 0))
    // What the list shows: for each app a header row, then its notifications
    readonly property var rows: NotificationText.groupByApp(entries)
    // The chosen notification, by its key (so it stays on the same one when others go),
    // and the ones that are folding away: { key: "dismiss" | "snooze" }
    property string cursorKey: ""
    property var leaving: ({})
    readonly property int cursor: {
        const i = rows.findIndex(r => r.key === cursorKey);
        return i >= 0 ? i : rows.findIndex(r => r.header !== true);
    }
    readonly property var cursorEntry: cursor >= 0 && cursor < rows.length && rows[cursor].header !== true ? rows[cursor] : null
    readonly property int freshCount: entries.filter(n => n.time > NotificationServer.newSince).length
    property bool showHelp: false
    // Ticks once a minute so "5m" stays right
    property date now: new Date()

    readonly property var shortcuts: [
        Nav.rowUpDown("Choose a notification"),
        {
            "k": ["Del"],
            "d": "Dismiss it (also X)"
        },
        {
            "k": ["Shift", "Del"],
            "d": "Dismiss its whole app (also X)"
        },
        {
            "k": ["↵"],
            "d": "Its main action, or open its link"
        },
        {
            "k": ["Y"],
            "d": "Copy the code in it"
        },
        {
            "k": ["O"],
            "d": "Open the link in it"
        },
        {
            "k": ["Z"],
            "d": "Snooze it for an hour"
        },
        {
            "k": ["D"],
            "d": "Do not disturb on / off"
        },
        {
            "k": ["T"],
            "d": "Do not disturb for 30 min, 1 h, 3 h, until off"
        },
        {
            "k": ["C"],
            "d": "Clear all"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]

    title: "Notifications"
    modal: true
    preferredWidth: Tokens.stageW
    preferredHeight: Math.min(520, Math.max(showHelp ? 400 : 240, Tokens.panelPad * 2 + Tokens.headerH + ruler.implicitHeight + Tokens.spaceMd + Tokens.spaceLg + list.contentHeight + (durations.visible ? durations.implicitHeight + Tokens.spaceMd : 0)))

    // Move to the next notification (not a group header, not one already folding away)
    function step(dir: int): void {
        for (let i = cursor + dir; i >= 0 && i < rows.length; i += dir) {
            if (rows[i].header !== true && !leaving[rows[i].key]) {
                cursorKey = rows[i].key;
                return;
            }
        }
    }

    // Fold these away, then dismiss (or snooze) them; the cursor goes to the next one
    // that stays, else the one before
    function leave(list, mode: string): void {
        if (list.length === 0)
            return;
        const skip = {};
        for (const e of list)
            skip[e.key] = true;
        const ok = r => r.header !== true && !skip[r.key] && !leaving[r.key];
        let next = rows.slice(cursor + 1).find(ok) ?? rows.slice(0, Math.max(0, cursor)).reverse().find(ok);
        const m = Object.assign({}, leaving);
        for (const e of list)
            m[e.key] = mode;
        leaving = m;
        cursorKey = next ? next.key : "";
        fold.restart();
    }

    // Dismiss (or snooze) everything that has folded away. Done here and not by
    // the cards: the list only builds the ones near the view, and may rebuild
    // them, so a card cannot be relied on to remove its own entry.
    function flush(): void {
        fold.stop();
        const marked = leaving;
        const gone = entries.filter(n => marked[n.key] === "dismiss");
        const later = entries.filter(n => marked[n.key] === "snooze");
        if (gone.length > 0)
            NotificationServer.dismissEntries(gone);
        if (later.length > 0)
            NotificationServer.snooze(later, 60);
        leaving = ({});
    }

    Timer {
        id: fold

        interval: Tokens.moveMs
        onTriggered: root.flush()
    }

    // What Enter does, and a click on a card that has a default action: run the main action
    // (the app's "default", else its first), else open its link; the notification is done with
    function primary(e): void {
        if (!e)
            return;
        const act = e.actions.find(a => a.id === "default") ?? e.actions[0];
        if (act && e.ref)
            NotificationServer.invokeAction(e, act.id);
        else if (NotificationText.linkOf(e) !== "")
            Quickshell.execDetached(["xdg-open", NotificationText.linkOf(e)]);
        else
            return;
        leave([e], "dismiss");
    }

    // The server keeps the unread count and silences toasts while the centre is open
    Component.onCompleted: NotificationServer.openCenter()
    Component.onDestruction: {
        // Closed while cards were still folding: finish the job
        flush();
        NotificationServer.closeCenter();
        NotificationServer.panelGone();
    }

    Keys.onPressed: event => {
        const intent = Nav.read(event, false);
        const e = cursorEntry;
        const shift = event.modifiers & Qt.ShiftModifier;
        if (intent === "help")
            showHelp = !showHelp;
        else if (showHelp || !Nav.plain(event))
            return;
        else if (intent === "down" || intent === "next")
            step(1);
        else if (intent === "up" || intent === "prev")
            step(-1);
        else if (intent === "accept")
            primary(e);
        else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace || event.key === Qt.Key_X)
            leave(shift && e ? entries.filter(n => n.appName === e.appName) : (e ? [e] : []), "dismiss");
        else if (event.key === Qt.Key_Y && e && NotificationText.codeOf(e) !== "")
            Quickshell.execDetached(["wl-copy", NotificationText.codeOf(e)]);
        else if (event.key === Qt.Key_O && e && NotificationText.linkOf(e) !== "")
            Quickshell.execDetached(["xdg-open", NotificationText.linkOf(e)]);
        else if (event.key === Qt.Key_Z)
            leave(e ? [e] : [], "snooze");
        else if (event.key === Qt.Key_D)
            NotificationServer.toggleDnd();
        else if (event.key === Qt.Key_T)
            durations.next();
        else if (event.key === Qt.Key_C)
            NotificationServer.clearHistory();
        else
            return;
        event.accepted = true;
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
        spacing: 0

        PanelHeader {
            title: "Notifications"
            status: NotificationServer.doNotDisturb ? durations.status : (root.freshCount > 0 ? root.freshCount + " new" : String(root.entries.length))
            statusColor: NotificationServer.doNotDisturb || root.freshCount > 0 ? Tokens.accent : Tokens.dim
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            Chip {
                size: 26
                active: NotificationServer.doNotDisturb
                onClicked: NotificationServer.toggleDnd()

                glyph: Component {
                    BellGlyph {
                        dnd: NotificationServer.doNotDisturb
                    }
                }
            }
            Chip {
                size: 26
                dimmed: root.entries.length === 0
                onClicked: NotificationServer.clearHistory()

                glyph: Component {
                    TrashGlyph {}
                }
            }
        }

        DndChoices {
            id: durations

            Layout.topMargin: Tokens.spaceMd
            on: NotificationServer.doNotDisturb
            until: NotificationServer.dndUntil
            clock12h: Config.clock12h
            onChosen: minutes => NotificationServer.setDnd(minutes)
        }

        // How much of the log is new (lit), and where the list is scrolled to (needle)
        BarRuler {
            id: ruler

            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceMd
            flat: true
            inset: 0
            glide: false
            fillX: root.freshCount > 0 ? Math.max(8, width * root.freshCount / Math.max(1, root.entries.length)) : -1
            markX: list.contentHeight > list.height ? width * Math.max(0, Math.min(1, list.contentY / (list.contentHeight - list.height))) : 0
            markOpacity: list.contentHeight > list.height && !root.showHelp ? 1 : 0
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg

            // Nothing in the log
            NoteEmpty {
                anchors.centerIn: parent
                visible: !root.showHelp && root.entries.length === 0
                dnd: NotificationServer.doNotDisturb
            }

            ListView {
                id: list

                anchors.fill: parent
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01 && root.entries.length > 0
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                // Matched by key, so an update changes its card in place and the
                // list keeps its scroll position
                model: ScriptModel {
                    values: root.rows
                    objectProp: "key"
                    onValuesChanged: Qt.callLater(list.syncCursor)
                }
                // The list shifts currentIndex itself when rows move: bind it again
                function syncCursor(): void {
                    forceLayout();
                    currentIndex = Qt.binding(() => root.cursor);
                }
                // The chosen notification: a soft outline that glides from card to card
                currentIndex: root.cursor
                highlightFollowsCurrentItem: true
                highlightMoveDuration: Tokens.moveMs
                highlightResizeDuration: 0
                highlightRangeMode: ListView.ApplyRange
                preferredHighlightBegin: 0
                preferredHighlightEnd: height
                highlight: Rectangle {
                    radius: Tokens.rowR
                    color: Tokens.hoverFill
                    border.width: 1
                    border.color: Tokens.outlineHi
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                delegate: Item {
                    id: cell

                    required property int index
                    required property var modelData
                    readonly property bool isHeader: modelData.header === true

                    width: list.width
                    height: body.item ? body.item.height : 0

                    Loader {
                        id: body

                        width: parent.width
                        sourceComponent: cell.isHeader ? groupHead : card
                    }

                    // An app's name, how many it has, and a button to clear them all
                    Component {
                        id: groupHead

                        Item {
                            height: cell.index > 0 ? 36 : 26

                            GroupHeader {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: Tokens.spaceMd
                                anchors.rightMargin: Tokens.spaceMd
                                anchors.bottomMargin: 2
                                title: cell.modelData.appName
                                count: cell.modelData.count
                                onActed: root.leave(root.entries.filter(n => n.appName === cell.modelData.appName), "dismiss")
                            }
                        }
                    }

                    // One notification: new ones carry the accent wash, critical ones a red one.
                    // The pointer moving over it chooses it; the close button is always there, faint
                    // until the card is chosen
                    Component {
                        id: card

                        Item {
                            id: note

                            readonly property var e: cell.modelData
                            readonly property string code: NotificationText.codeOf(e)
                            readonly property string link: NotificationText.linkOf(e)
                            readonly property bool fresh: e.time > NotificationServer.newSince
                            readonly property bool chosen: cell.index === root.cursor
                            // Set when it is dismissed or snoozed: it fades and folds away, then goes
                            readonly property string leaveMode: root.leaving[e.key] ?? ""
                            readonly property bool leaving: leaveMode !== ""
                            // This card's own entrance, a little later for each one
                            readonly property real appear: Math.max(0, Math.min(1, (root.reveal - 0.22 - Math.min(cell.index, 8) * 0.04) / 0.3))

                            height: leaving ? 0 : content.implicitHeight + 20
                            opacity: leaving ? 0 : appear
                            clip: true
                            transform: Translate {
                                y: (1 - note.appear) * 8
                            }
                            Behavior on height {
                                enabled: note.leaving

                                NumberAnimation {
                                    duration: Tokens.moveMs
                                    easing.type: Tokens.easeMove
                                }
                            }
                            Behavior on opacity {
                                enabled: note.leaving

                                NumberAnimation {
                                    duration: Tokens.fadeMs
                                }
                            }

                            WashHighlight {
                                anchors.fill: parent
                                visible: note.fresh || note.e.critical
                                tint: note.e.critical ? Tokens.critical : Tokens.accent
                                strength: note.e.critical ? 0.16 : 0.09
                            }

                            // Handlers, not a MouseArea: the buttons on the card keep their own clicks.
                            // Only the pointer really moving chooses the card, so a list that changes
                            // under a resting pointer cannot steal the choice from the keys.
                            HoverHandler {
                                id: hov

                                onPointChanged: {
                                    if (hovered)
                                        root.cursorKey = note.e.key;
                                }
                            }
                            // A click does its default action, when the app gave one; a middle click dismisses
                            TapHandler {
                                acceptedButtons: Qt.LeftButton
                                onTapped: {
                                    if (note.e.actions.some(a => a.id === "default"))
                                        root.primary(note.e);
                                }
                            }
                            TapHandler {
                                acceptedButtons: Qt.MiddleButton
                                onTapped: root.leave([note.e], "dismiss")
                            }

                            NoteBody {
                                id: content

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 10
                                anchors.leftMargin: 12
                                anchors.rightMargin: 38
                                icon: NotificationText.iconSource(note.e)
                                letter: NotificationText.initial(note.e.appName)
                                age: NotificationText.ago(note.e.time, root.now)
                                summary: note.e.summary
                                body: note.e.body
                                critical: note.e.critical
                                hasExtra: note.e.actions.some(a => a.text !== "" || a.id !== "default") || note.code !== "" || note.link !== ""

                                NoteActions {
                                    Layout.fillWidth: true
                                    actions: note.e.ref ? note.e.actions : []
                                    code: note.code
                                    link: note.link
                                    onInvoked: id => NotificationServer.invokeAction(note.e, id)
                                    onCopyCode: Quickshell.execDetached(["wl-copy", note.code])
                                    onOpenLink: Quickshell.execDetached(["xdg-open", note.link])
                                }
                            }

                            Chip {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 10
                                size: 22
                                opacity: note.chosen || hov.hovered ? 1 : 0.45
                                onClicked: root.leave([note.e], "dismiss")

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Tokens.fadeMs
                                    }
                                }

                                glyph: Component {
                                    CloseGlyph {}
                                }
                            }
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

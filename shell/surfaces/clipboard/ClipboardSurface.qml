// The clipboard: everything you copied, newest first. Type to search, Enter copies, Shift+Enter
// copies and pastes it into the window you came from.
//
// Above the search field the bar's ruler (laid flat) shows how far the search narrowed the
// history, its needle the entry the cursor is on. The filters (all, text, links, images,
// pinned) sit under the field. On the left the history, each entry with a plate that says
// what it is (a thumbnail for an image, a swatch for a colour); on the right the entry in
// full, and what can be done with it. What is plainly a secret is dots until you ask.
//
// The history, the pins and private mode are in ClipboardState; what is done with an entry is
// ClipboardActions. This file is only what is on screen: the filter, the search, the cursor,
// which entries are ticked, and the keys. Shortcuts are not printed here; the "?" chip shows them.
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property var shortcuts: [
        {
            "k": ["↑", "↓"],
            "d": "Move (also Tab)"
        },
        {
            "k": ["←", "→"],
            "d": "Change the filter (empty search)"
        },
        {
            "k": ["↵"],
            "d": "Copy, or join the ticked ones"
        },
        {
            "k": ["Shift", "↵"],
            "d": "Copy it and paste it"
        },
        {
            "k": ["Ctrl", "Space"],
            "d": "Tick a row, or right click (Ctrl+Shift+A: all)"
        },
        {
            "k": ["Del"],
            "d": "Remove (also Ctrl+D)"
        },
        {
            "k": ["Ctrl", "P"],
            "d": "Pin or unpin"
        },
        {
            "k": ["Alt", "1–4"],
            "d": "The buttons under the entry"
        },
        {
            "k": ["Ctrl", "O"],
            "d": "Open it (Ctrl+S saves an image)"
        },
        {
            "k": ["Ctrl", "E"],
            "d": "Show a hidden secret"
        },
        {
            "k": ["Ctrl", "I"],
            "d": "Private mode"
        }
    ]

    property string filter: "all"
    property string cursorId: ""
    property var ticked: ({})
    property bool showHelp: false
    property bool revealed: false
    property bool wipeArmed: false

    // The history as shown: the filter, then the search (best match first)
    readonly property var shown: {
        const base = filter === "pinned" ? ClipboardState.pinEntries : ClipboardState.entries;
        const q = search.text.trim();
        const out = [];
        for (let i = 0; i < base.length; i++) {
            const e = base[i];
            if ((filter === "text" && (e.kind === "image" || e.kind === "link")) || (filter === "link" && e.kind !== "link") || (filter === "image" && e.kind !== "image"))
                continue;
            // What a secret says is not searched: it is hidden
            const s = q === "" ? 0 : Fuzzy.score((e.kind === "secret" ? "" : e.preview) + " " + e.app + " " + ClipText.kindLabels[e.kind], q);
            if (s >= 0)
                out.push({
                    "e": e,
                    "s": s,
                    "i": i
                });
        }
        if (q !== "")
            out.sort((a, b) => b.s - a.s || a.i - b.i);
        return out.map(x => x.e);
    }
    readonly property int cursor: Math.max(0, shown.findIndex(e => e.id === cursorId))
    readonly property var cur: shown.length > 0 ? shown[cursor] : null
    readonly property int tickedCount: Object.keys(ticked).length
    readonly property int total: ClipboardState.counts[filter]
    readonly property real share: search.text.trim() === "" ? 1 : Math.max(0.05, shown.length / Math.max(1, total))
    readonly property string fullText: cur && !cur.binary ? (ClipboardState.textOf(cur) || cur.preview) : ""
    readonly property var curFacts: ClipText.factsFor(cur, cur && ClipboardState.textOf(cur) !== "" ? fullText : "")
    readonly property var curActions: ClipText.actionsFor(cur)
    // Only text can be pinned, and not a secret
    readonly property bool canPin: cur !== null && !cur.binary && cur.kind !== "secret"

    kind: "stage"
    modal: true
    preferredWidth: 720
    preferredHeight: Tokens.panelPad * 2 + header.implicitHeight + Tokens.spaceMd + ruler.implicitHeight + Tokens.spaceMd + Tokens.searchH + Tokens.spaceMd + 24 + Tokens.spaceLg + bodyH
    readonly property int bodyH: 380
    focusItem: search.field

    function pick(i: int): void {
        if (shown.length > 0)
            cursorId = shown[Math.max(0, Math.min(shown.length - 1, i))].id;
    }

    function stepFilter(dir: int): void {
        const all = ClipText.filters;
        const i = all.findIndex(f => f.id === filter);
        filter = all[(i + dir + all.length) % all.length].id;
        cursorId = "";
    }

    function tick(e): void {
        const t = Object.assign({}, ticked);
        if (t[e.id])
            delete t[e.id];
        else
            t[e.id] = true;
        ticked = t;
    }

    // Enter: the ticked ones joined, else the entry under the cursor
    function copyCurrent(paste: bool): void {
        if (tickedCount > 0)
            ClipboardActions.copyMany(shown.filter(e => ticked[e.id]));
        else
            ClipboardActions.copyEntry(cur, paste);
    }

    // Delete: the ticked ones, else the entry under the cursor; the cursor stays about where it was
    function remove(): void {
        const gone = tickedCount > 0 ? shown.filter(e => ticked[e.id]) : (cur ? [cur] : []);
        if (gone.length === 0)
            return;
        const keep = shown.filter(e => !gone.includes(e));
        const at = Math.min(cursor, keep.length - 1);
        ClipboardState.deleteEntries(gone);
        ticked = {};
        cursorId = at >= 0 ? keep[at].id : "";
    }

    // Ctrl+P and the Pin button. Unpinning inside the Pinned list takes the row away, so the
    // cursor stays about where it was, as it does for Delete
    function togglePin(): void {
        const next = filter === "pinned" ? shown.filter(e => e !== cur)[Math.min(cursor, shown.length - 2)] : null;
        ClipboardActions.togglePin(cur);
        cursorId = next ? next.id : cursorId;
    }

    function keyed(event): void {
        const intent = Nav.read(event, true);
        const ctrl = event.modifiers & Qt.ControlModifier;
        const alt = event.modifiers & Qt.AltModifier;
        const k = event.key;
        // "?" is text once you have typed something, as in the launcher
        if (event.text === "?" && (search.text === "" || showHelp)) {
            showHelp = !showHelp;
        } else if (showHelp) {
            if (k === Qt.Key_Escape)
                showHelp = false;
        } else if (k === Qt.Key_Escape) {
            if (tickedCount > 0)
                ticked = {};
            else if (wipeArmed)
                wipeArmed = false;
            else if (search.text !== "")
                search.text = "";
            else
                closeRequested();
        } else if (intent === "down" || intent === "next") {
            pick(cursor + 1);
        } else if (intent === "up" || intent === "prev") {
            pick(cursor - 1);
        } else if (k === Qt.Key_PageDown || k === Qt.Key_PageUp) {
            pick(cursor + (k === Qt.Key_PageDown ? 6 : -6));
        } else if ((intent === "left" || intent === "right") && search.text === "") {
            stepFilter(intent === "right" ? 1 : -1);
        } else if (intent === "accept") {
            copyCurrent(event.modifiers & Qt.ShiftModifier);
        } else if ((k === Qt.Key_Delete && search.text === "") || (ctrl && k === Qt.Key_D)) {
            remove();
        } else if (ctrl && k === Qt.Key_P) {
            togglePin();
        } else if (ctrl && k === Qt.Key_Space && cur) {
            tick(cur);
        } else if (ctrl && k === Qt.Key_A && (event.modifiers & Qt.ShiftModifier)) {
            ticked = Object.fromEntries(shown.map(e => [e.id, true]));
        } else if (ctrl && k === Qt.Key_E) {
            revealed = !revealed;
        } else if (ctrl && k === Qt.Key_O) {
            ClipboardActions.runAction("open", cur);
        } else if (ctrl && k === Qt.Key_S && cur && cur.kind === "image") {
            ClipboardActions.runAction("save", cur);
        } else if (ctrl && k === Qt.Key_I) {
            ClipboardState.setPaused(!ClipboardState.paused);
        } else if (alt && k >= Qt.Key_1 && k <= Qt.Key_4 && curActions[k - Qt.Key_1]) {
            ClipboardActions.runAction(curActions[k - Qt.Key_1].id, cur);
        } else {
            return;
        }
        event.accepted = true;
    }

    onCurChanged: {
        revealed = false;
        ClipboardState.ensureText(cur);
        ClipboardState.ensureImage(cur);
    }
    onShownChanged: {
        if (cursorId === "" && shown.length > 0)
            cursorId = shown[0].id;
    }

    // The history list's rows, kept in step with `shown` without rebuilding the list
    SyncedModel {
        id: rows

        source: root.shown
        // Search results are ranked, not in time order, so they get no day headings
        sectionsOf: search.text.trim() === "" ? ClipText.daysOf : null
    }

    Timer {
        interval: 3000
        running: root.wipeArmed
        onTriggered: root.wipeArmed = false
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
        spacing: 0

        PanelHeader {
            id: header

            Layout.bottomMargin: Tokens.spaceMd
            title: "Clipboard"
            status: ClipboardState.paused ? "Private" : ""
            statusColor: Tokens.accent
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            // Keeping history; off is private mode
            Toggle {
                anchors.verticalCenter: parent.verticalCenter
                on: !ClipboardState.paused
                onClicked: ClipboardState.setPaused(!ClipboardState.paused)
            }
        }

        // How far the search narrowed the history, and where the cursor is in it
        BarRuler {
            id: ruler

            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spaceMd
            flat: true
            inset: 0
            // Only while a search narrows the history
            opacity: search.text === "" ? 0 : 1
            fillX: root.share < 1 ? width * root.share : -1
            markX: root.shown.length > 0 ? width * root.share * (root.cursor + 0.5) / root.shown.length : 0
            markOpacity: root.shown.length > 0 ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }
            Behavior on fillX {
                NumberAnimation {
                    duration: Tokens.moveMs
                    easing.type: Tokens.easeMove
                }
            }
        }

        SearchPill {
            id: search

            Layout.fillWidth: true
            led: true
            placeholder: ClipboardState.paused ? "Private: new copies are not kept" : "Search what you copied"
            trailing: root.shown.length + " / " + root.total
            onKeyPressed: event => root.keyed(event)
        }

        // The filters, and the two switches at the right end
        FilterBar {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceMd
            filters: ClipText.filters
            current: root.filter
            counts: ClipboardState.counts
            armed: root.wipeArmed
            onPicked: id => {
                root.filter = id;
                root.cursorId = "";
            }
            onClearPressed: {
                if (root.wipeArmed)
                    ClipboardState.wipe();
                root.wipeArmed = !root.wipeArmed;
            }
        }

        // The two panes, and the shortcut sheet over them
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

                // The two wells the list and the entry rest in
                Rectangle {
                    anchors.fill: detail
                    anchors.margins: -Tokens.spaceLg
                    radius: Tokens.rowR
                    color: Tokens.well
                    border.width: 1
                    border.color: Tokens.outline
                }
                Rectangle {
                    width: history.width + 2 * Tokens.spaceSm
                    height: parent.height
                    radius: Tokens.rowR
                    color: Tokens.well
                    border.width: 1
                    border.color: Tokens.outline
                }
                SelectList {
                    id: history

                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.margins: Tokens.spaceSm
                    width: 312
                    rowHeight: 50
                    model: rows
                    cursor: root.cursor
                    reveal: root.reveal
                    empty: ClipboardState.loaded ? (search.text !== "" ? "Nothing matches" : (root.filter === "pinned" ? "Nothing pinned yet. Pick an entry in All and press Pin" : "Nothing copied yet")) : "Loading…"
                    onHoverIndex: index => root.pick(index)
                    highlight: WashHighlight {}
                    // Keeps a day's heading in view above its first row
                    preferredHighlightBegin: 24

                    section.property: "section"
                    section.delegate: Item {
                        required property string section

                        width: ListView.view.width
                        height: section === "" ? 0 : 24
                        visible: section !== ""

                        Caption {
                            x: Tokens.spaceMd
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.section
                        }
                    }

                    delegate: PanelRow {
                        id: row

                        required property var entry

                        onClicked: ClipboardActions.copyEntry(entry, false)

                        // Right click ticks the row for joining
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: root.tick(row.entry)
                        }

                        ClipRow {
                            kind: row.entry.kind
                            lit: row.current
                            thumb: ClipboardState.thumbUrl(row.entry)
                            swatch: row.entry.preview.trim()
                            text: row.entry.kind === "secret" ? "••••••••••" : (row.entry.kind === "image" ? "Image  " + row.entry.imgDims : ClipText.oneLine(row.entry.preview))
                            ticked: root.ticked[row.entry.id] === true
                            pinned: ClipboardState.isPinned(row.entry)
                            age: ClipText.ago(row.entry.t)
                            detail: ClipText.kindLabels[row.entry.kind] + (row.entry.app !== "" && row.entry.app !== "Pinned" ? "  ·  " + row.entry.app : "")
                        }
                    }
                }

                ClipDetail {
                    id: detail

                    anchors.left: history.right
                    // Past the list's well, the gap, and the inside of this one
                    anchors.leftMargin: Tokens.spaceSm + Tokens.spaceMd + Tokens.spaceLg
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: Tokens.spaceLg
                    anchors.topMargin: Tokens.spaceLg
                    anchors.bottomMargin: Tokens.spaceLg
                    visible: root.cur !== null
                    kind: root.cur ? root.cur.kind : "text"
                    title: root.cur ? ClipText.kindLabels[root.cur.kind] : ""
                    thumb: ClipboardState.thumbUrl(root.cur)
                    text: root.fullText
                    image: ClipboardState.thumbUrl(root.cur)
                    revealed: root.revealed
                    notations: root.cur && root.cur.kind === "color" ? [ClipText.colorAs("rgb", root.fullText), ClipText.colorAs("hsl", root.fullText)] : []
                    facts: root.curFacts
                    actions: root.curActions
                    canPin: root.canPin
                    pinned: root.cur !== null && ClipboardState.isPinned(root.cur)
                    ticked: root.tickedCount
                    note: ClipboardState.note
                    noteBad: ClipboardState.noteIsError
                    onPicked: id => ClipboardActions.runAction(id, root.cur)
                    onPinPressed: root.togglePin()
                    onCopyPressed: root.copyCurrent(false)
                    onPastePressed: root.copyCurrent(true)
                    onRemovePressed: root.remove()
                }
            }

            ShortcutSheet {
                anchors.left: parent.left
                anchors.top: parent.top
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

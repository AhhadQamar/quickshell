// The download center, over services/Downloads (aria2).
// A speed history, then the downloads as a list whose single highlight glides between
// them (the chosen one shows its progress as a segmented ruler). Type to filter by name.
//
// Opens like the other panels: a PanelHeader (title, how many are running, the search
// field and the "?" chip). Shortcuts are not printed here; the "?" chip shows them
// (see ShortcutSheet), and lists only the keys that work today.
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    // What the service reads from aria2, as the list draws it
    readonly property var items: Downloads.rows.map(r => ({
                "gid": r.gid,
                "name": r.name,
                "meta": Aria2.statusLine(r),
                "progress": r.state === "done" || r.state === "seeding" ? 1 : r.fraction,
                "status": Aria2.panelStatus(r.state),
                "kind": r.kind,
                "state": r.state
            }))
    readonly property var shown: {
        const q = search.text.toLowerCase().trim();
        return items.filter(i => q === "" || i.name.toLowerCase().indexOf(q) >= 0);
    }
    readonly property int running: Downloads.running
    readonly property int rowH: 58
    readonly property int maxRows: 6
    property bool showHelp: false
    property int cursor: 0

    // The speed history as tick heights (3..16 px), the fastest sample being the tallest
    readonly property var speedHistory: {
        const h = Downloads.speedHistory;
        const top = Math.max(1, ...h);
        const out = h.map(v => 3 + 13 * v / top);
        while (out.length < Downloads.historyLength)
            out.unshift(3);
        return out;
    }
    readonly property var chosen: shown[cursor] ?? null

    readonly property var shortcuts: [
        {
            "k": ["↑", "↓"],
            "d": "Choose a download"
        },
        {
            "k": ["Enter"],
            "d": "Add a pasted link, or open (finished) or pause and resume"
        },
        {
            "k": ["Ctrl", "P"],
            "d": "Pause or resume"
        },
        {
            "k": ["Ctrl", "R"],
            "d": "Retry a failed one"
        },
        {
            "k": ["Ctrl", "O"],
            "d": "Show in the file manager"
        },
        {
            "k": ["Del"],
            "d": "Cancel or remove"
        },
        {
            "k": ["Ctrl", "D"],
            "d": "Clear the finished ones"
        },
        {
            "k": ["Esc"],
            "d": "Clear the search, then close"
        }
    ]

    // The drawn picture for each kind of download (the row colours it)
    Component {
        id: downloadPic

        DownloadGlyph {}
    }
    Component {
        id: videoPic

        VideoGlyph {}
    }
    Component {
        id: filePic

        FileGlyph {}
    }
    Component {
        id: folderPic

        FolderGlyph {}
    }

    function pictureOf(kind: string): Component {
        return kind === "video" ? videoPic : (kind === "file" ? filePic : (kind === "archive" ? folderPic : downloadPic));
    }

    // Ctrl+letter acts on the chosen download (the search field keeps the plain letters)
    function act(event): bool {
        const c = chosen;
        // A link typed or pasted into the search field is added with Enter
        const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        if (isEnter && /^\s*(magnet:|https?:|ftp:|sftp:)/i.test(search.text)) {
            if (Downloads.addText(search.text) > 0)
                search.text = "";
            return true;
        }
        if (event.key === Qt.Key_Delete) {
            if (c)
                Downloads.remove(c.gid);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (!c)
                return false;
            if (c.state === "done" || c.state === "seeding")
                Downloads.open(c.gid);
            else if (c.state === "failed")
                Downloads.retry(c.gid);
            else
                Downloads.togglePause(c.gid);
        } else if (event.modifiers & Qt.ControlModifier) {
            if (event.key === Qt.Key_P && c)
                Downloads.togglePause(c.gid);
            else if (event.key === Qt.Key_R && c)
                Downloads.retry(c.gid);
            else if (event.key === Qt.Key_O && c)
                Downloads.reveal(c.gid);
            else if (event.key === Qt.Key_D)
                Downloads.clearFinished();
            else
                return false;
        } else {
            return false;
        }
        return true;
    }

    function move(step: int): void {
        if (shown.length === 0)
            return;
        cursor = (cursor + step + shown.length) % shown.length;
    }

    onShownChanged: cursor = 0

    focusItem: search.field
    title: "Downloads"
    modal: false
    preferredWidth: Tokens.stageW + 120
    // As tall as the list is long (up to five rows), counted on all downloads so the
    // panel keeps its size while you filter
    preferredHeight: Tokens.panelPad * 2 + Tokens.headerH + Tokens.spaceLg + 18 + Tokens.spaceMd + 14 + Tokens.spaceLg + Math.max(2, Math.min(items.length, maxRows)) * (rowH + 2)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
        spacing: 0

        PanelHeader {
            title: "Downloads"
            status: Downloads.down ? "aria2 is not running" : (Downloads.message !== "" ? Downloads.message : root.running + " active")
            statusColor: Downloads.down || Downloads.message !== "" ? Tokens.critical : Tokens.dim
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            SearchPill {
                id: search

                width: 180
                placeholder: "Search"
                onKeyPressed: event => {
                    if (root.act(event)) {
                        event.accepted = true;
                        return;
                    }
                    const intent = Nav.read(event, true);
                    if (intent === "down" || intent === "next")
                        root.move(1);
                    else if (intent === "up" || intent === "prev")
                        root.move(-1);
                    else if (event.key === Qt.Key_Escape) {
                        if (search.text !== "")
                            search.text = "";
                        else
                            root.closeRequested();
                    } else
                        return;
                    event.accepted = true;
                }
            }
        }

        Timeline {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceLg
            Layout.preferredHeight: 18
            samples: root.speedHistory
            nowIndex: root.speedHistory.length - 1
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceMd

            Caption {
                Layout.fillWidth: true
                text: Downloads.note !== "" ? Downloads.note : (DownloadStatus.progress >= 0 ? "Overall " + Math.round(DownloadStatus.progress * 100) + "%" : "Idle")
                color: Downloads.noteIsError ? Tokens.critical : Tokens.dim
            }
            Caption {
                text: Aria2.rate(Downloads.stat.downloadSpeed) + " · " + root.running + " active"
            }
        }

        // The list and the shortcut sheet lie on top of each other and cross-fade, so the
        // panel never changes size when the sheet opens
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg

            SelectList {
                anchors.fill: parent
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01
                rowHeight: root.rowH
                model: root.shown
                cursor: root.cursor
                reveal: root.reveal
                empty: Downloads.down ? "aria2 is not running" : (search.text !== "" ? "No downloads match" : "No downloads yet")
                onHoverIndex: index => root.cursor = index

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                delegate: PanelRow {
                    id: row

                    required property var modelData

                    TransferRow {
                        anchors.fill: parent
                        name: row.modelData.name
                        meta: row.modelData.meta
                        progress: row.modelData.progress
                        status: row.modelData.status
                        current: row.current
                        glyph: root.pictureOf(row.modelData.kind)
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

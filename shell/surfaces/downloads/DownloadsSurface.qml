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
    readonly property int rowH: 52
    readonly property int maxRows: 5
    property bool showHelp: false
    property int cursor: 0
    // A failed download that the next link typed here replaces (Ctrl+E)
    property string relinkGid: ""
    readonly property bool linkLike: /^\s*(magnet:|https?:|ftp:|sftp:|curl\s|\/.+\.(torrent|metalink|meta4)\b)/i.test(search.text)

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
            "k": ["Ctrl", "Shift", "R"],
            "d": "Retry every failed one"
        },
        {
            "k": ["Ctrl", "T"],
            "d": "Choose the files of a torrent"
        },
        {
            "k": ["Ctrl", "↑", "↓"],
            "d": "Move a waiting download in the queue (add Shift: to the top)"
        },
        {
            "k": ["Ctrl", "M"],
            "d": "Speed limit for this download"
        },
        {
            "k": ["Ctrl", "G"],
            "d": "Grab the video behind the typed or copied link"
        },
        {
            "k": ["Ctrl", "Q"],
            "d": "Video quality for new grabs"
        },
        {
            "k": ["Ctrl", "E"],
            "d": "Give a failed one a new link (paste it, then Enter)"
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
        if (DownloadTorrent.key(event) || DownloadPreview.key(event))
            return true;
        // A link typed or pasted into the search field is added with Enter
        const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        if (isEnter && linkLike) {
            const text = search.text;
            if (relinkGid !== "") {
                if (DownloadAdd.relink(relinkGid, text)) {
                    search.text = "";
                    relinkGid = "";
                }
            } else if (DownloadAdd.addText(text, "", true, null) > 0 || DownloadPreview.busy) {
                search.text = "";
            }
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
            else if (event.key === Qt.Key_R && (event.modifiers & Qt.ShiftModifier))
                DownloadAdd.retryAllFailed();
            else if (event.key === Qt.Key_R && c)
                Downloads.retry(c.gid);
            else if (event.key === Qt.Key_T && c)
                DownloadTorrent.openFor(c.gid)
            else if ((event.key === Qt.Key_Up || event.key === Qt.Key_Down) && c)
                DownloadQueue.move(c.gid, (event.modifiers & Qt.ShiftModifier) ? "top" : (event.key === Qt.Key_Up ? "up" : "down"))
            else if (event.key === Qt.Key_M && c)
                DownloadQueue.cycleLimit(c.gid)
            else if (event.key === Qt.Key_G)
                DownloadGrabs.grabLink(search.text !== "" ? search.text : DownloadAdd.clipText)
            else if (event.key === Qt.Key_Q)
                DownloadGrabs.cycleQuality()
            else if (event.key === Qt.Key_E && c)
                startRelink(c)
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

    function startRelink(c: var): void {
        if (c.state !== "failed") {
            Downloads.say("A new link is for a failed download: choose one first", true);
            return;
        }
        relinkGid = c.gid;
        search.text = DownloadAdd.clipText;
        search.field.selectAll();
    }

    function move(step: int): void {
        if (shown.length === 0)
            return;
        cursor = (cursor + step + shown.length) % shown.length;
    }

    onShownChanged: cursor = 0
    Component.onCompleted: {
        DownloadAdd.readClip();
        DownloadTorrent.next();
    }

    focusItem: search.field
    title: "Downloads"
    modal: false
    preferredWidth: Tokens.stageW
    // As tall as the list is long (up to five rows), counted on all downloads so the
    // panel keeps its size while you filter
    preferredHeight: Tokens.panelPad * 2 + Tokens.headerH + Tokens.spaceLg + 18 + Tokens.spaceMd + 24 + Tokens.spaceLg + Math.max(Math.max(2, Math.min(items.length, maxRows)) * (rowH + 2), DownloadPreview.open ? 200 : 0, DownloadTorrent.open ? 290 : 0)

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
                        if (search.text !== "") {
                            search.text = "";
                            root.relinkGid = "";
                        } else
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
            Layout.preferredHeight: 24

            Caption {
                Layout.fillWidth: true
                text: root.relinkGid !== "" ? "New link for " + (Downloads.rowMap[root.relinkGid]?.name ?? "") + " · Enter" : (Downloads.note !== "" ? Downloads.note : (root.linkLike ? "Enter adds it" : (DownloadStatus.progress >= 0 ? "Overall " + Math.round(DownloadStatus.progress * 100) + "%" : "Idle")))
                color: Downloads.noteIsError ? Tokens.critical : Tokens.dim
                elide: Text.ElideRight
            }
            PickChip {
                visible: DownloadAdd.clipText !== "" && search.text === ""
                text: "Paste link"
                onClicked: DownloadAdd.pasteClipboard()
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
                opacity: root.showHelp || DownloadPreview.open || DownloadTorrent.open ? 0 : 1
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

            ConfirmSheet {
                anchors.fill: parent
                anchors.topMargin: Tokens.spaceMd
                opacity: DownloadPreview.open && !root.showHelp ? 1 : 0
                visible: opacity > 0.01
                title: DownloadPreview.title
                sub: DownloadPreview.sub
                lines: DownloadPreview.lines
                yes: DownloadPreview.yes
                alt: DownloadPreview.alt
                onAccepted: DownloadPreview.accept()
                onAlternated: DownloadPreview.alternate()
                onCancelled: DownloadPreview.close()

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }

            FilePickSheet {
                anchors.fill: parent
                anchors.topMargin: Tokens.spaceMd
                opacity: DownloadTorrent.open && !root.showHelp ? 1 : 0
                visible: opacity > 0.01
                title: DownloadTorrent.name
                sub: DownloadTorrent.count + " of " + DownloadTorrent.files.length + " files · " + Aria2.bytes(DownloadTorrent.bytes) + " of " + Aria2.bytes(DownloadTorrent.total)
                files: DownloadTorrent.files
                cursor: DownloadTorrent.cur
                first: DownloadTorrent.first
                pageRows: DownloadTorrent.pageRows
                sizeText: Aria2.bytes
                onToggled: i => {
                    DownloadTorrent.cur = i;
                    DownloadTorrent.toggle(i);
                }
                onAccepted: DownloadTorrent.apply()
                onSelectAll: DownloadTorrent.setAll("all")
                onSelectNone: DownloadTorrent.setAll("none")
                onCancelled: DownloadTorrent.cancel()

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }

            DropArea {
                anchors.fill: parent
                onDropped: drop => DownloadAdd.handleDrop(drop)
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

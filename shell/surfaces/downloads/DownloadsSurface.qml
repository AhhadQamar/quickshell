// The download center. SAMPLE DATA for now: phase 2 binds `items` to services/Downloads.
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
import qs.host

Surface {
    id: root

    // SAMPLE DATA
    readonly property var items: [
        {
            "name": "ubuntu-26.04-desktop.iso",
            "meta": "3.1 of 5.8 GB · 42 MB/s",
            "progress": 0.54,
            "status": "running",
            "kind": "download"
        },
        {
            "name": "lecture-07.mp4",
            "meta": "212 of 640 MB · 8.4 MB/s",
            "progress": 0.33,
            "status": "running",
            "kind": "video"
        },
        {
            "name": "paper-final.pdf",
            "meta": "Paused · 1.2 of 4.8 MB",
            "progress": 0.25,
            "status": "paused",
            "kind": "file"
        },
        {
            "name": "wallpapers.zip",
            "meta": "Done · 148 MB",
            "progress": 1,
            "status": "done",
            "kind": "archive"
        }
    ]
    readonly property var shown: {
        const q = search.text.toLowerCase().trim();
        return items.filter(i => q === "" || i.name.toLowerCase().indexOf(q) >= 0);
    }
    readonly property int running: items.filter(i => i.status === "running").length
    readonly property int rowH: 52
    readonly property int maxRows: 5
    property bool showHelp: false
    property int cursor: 0

    readonly property var speedHistory: {
        var a = [];
        for (var i = 0; i < 64; i++)
            a.push(5 + 8 * Math.exp(-Math.pow((i - 26) / 9, 2)));
        return a;
    }

    // Only keys that work today; the real actions (pause, remove, retry, open) join them
    // when the downloads service is ported
    readonly property var shortcuts: [
        {
            "k": ["↑", "↓"],
            "d": "Choose a download"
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

    function move(step: int): void {
        if (shown.length === 0)
            return;
        cursor = (cursor + step + shown.length) % shown.length;
    }

    onShownChanged: cursor = 0

    focusItem: search.field
    title: "Downloads"
    modal: false
    preferredWidth: Tokens.stageW
    // As tall as the list is long (up to five rows), counted on all downloads so the
    // panel keeps its size while you filter
    preferredHeight: Tokens.panelPad * 2 + Tokens.headerH + Tokens.spaceLg + 18 + Tokens.spaceMd + 14 + Tokens.spaceLg + Math.min(items.length, maxRows) * (rowH + 2)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
        spacing: 0

        PanelHeader {
            title: "Downloads"
            status: root.running + " active"
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            SearchPill {
                id: search

                width: 180
                placeholder: "Search"
                onKeyPressed: event => {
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
            nowIndex: 26
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceMd

            Caption {
                Layout.fillWidth: true
                text: "Overall 41%"
            }
            Caption {
                text: "54 MB/s · " + root.running + " active"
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
                empty: "No downloads match"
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

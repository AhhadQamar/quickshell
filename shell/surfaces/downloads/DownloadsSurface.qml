// The download center, over services/Downloads (aria2) and services/DownloadView.
// One wide card, like the old shell's: the speed big over a hill of the last minute, tabs with
// tool buttons, the list hung off a spine (a node per download, a caption per group; the row
// under the cursor shows a ruler and its actions), and at the bottom a field to add links
// with and one to search with.
//
// Focus starts in the search field: typing filters, a pasted link plus Enter adds it. The add
// field (Ctrl+N, or a click) takes links without the search getting in the way. Shortcuts are
// listed by the "?" button or the ? key (see DlHelp).
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int pad: Tokens.panelPad
    readonly property int gap: Tokens.spaceMd
    readonly property int headH: 112
    readonly property int barH: 28
    readonly property int footH: Tokens.searchH + 2
    readonly property int extraH: 28
    property bool showHelp: false
    // Open on a row (a second click or Ctrl+I): its details show under it
    property string expandedGid: ""
    property string tip: ""
    readonly property bool sheetOpen: showHelp || DownloadPreview.open || DownloadTorrent.open
    // Under the list: the video quality while writing a link, the clipboard's link otherwise
    readonly property bool extraOn: !sheetOpen && (add.field.activeFocus || add.text !== "" || DownloadAdd.clipText !== "")
    readonly property int chrome: pad * 2 + headH + barH + 1 + footH + gap * 5 + (extraOn ? extraH + gap : 0)
    readonly property int sheetMin: showHelp ? 404 : (DownloadTorrent.open ? 296 : (DownloadPreview.open ? 250 : 0))
    readonly property int bodyH: Math.max(sheetMin, Math.min(Math.max(130, list.contentHeight + 4), Math.max(130, Tokens.maxStageH - chrome)))

    focusItem: search.field
    title: "Downloads"
    modal: false
    preferredWidth: 740
    preferredHeight: chrome + bodyH

    // Do the natural thing to a download: open it, retry it, or pause or resume it
    function activate(c: var): void {
        if (c.state === "done" || c.state === "seeding")
            Downloads.open(c.gid);
        else if (c.state === "failed")
            Downloads.retry(c.gid);
        else
            Downloads.togglePause(c.gid);
    }

    // The add field's Enter: a link, or the new link of a failed download
    function submitAdd(): void {
        const v = DownloadView;
        if (v.relinkGid !== "") {
            if (DownloadAdd.relink(v.relinkGid, add.text)) {
                add.text = "";
                v.relinkGid = "";
                add.flash();
            }
        } else if (DownloadAdd.addText(add.text, "", true, null) > 0 || DownloadPreview.busy) {
            add.text = "";
            add.flash();
        }
    }

    // A click on a row: choose it; on the chosen one, open or close its details; with Ctrl, tick it
    function rowClicked(gid: string, ctrl: bool): void {
        const v = DownloadView;
        const i = v.shown.findIndex(r => r.gid === gid);
        if (i < 0)
            return;
        if (ctrl)
            v.toggleTick(gid);
        else if (v.cursor === i)
            expandedGid = expandedGid === gid ? "" : gid;
        else
            v.cursor = i;
        search.field.forceActiveFocus();
    }

    // Ctrl+letter acts on the chosen download (the fields keep the plain letters)
    function act(event): bool {
        const v = DownloadView;
        const c = v.chosen;
        if (DownloadTorrent.key(event) || DownloadPreview.key(event))
            return true;
        const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        // "?" on an empty field shows or hides the keys (in a field with text it is a character)
        if (event.text === "?" && (add.field.activeFocus ? add.text : search.text) === "") {
            showHelp = !showHelp;
            return true;
        }
        // A link typed or pasted into the search field is added with Enter
        if (isEnter && v.linkLike) {
            if (DownloadAdd.addText(search.text, "", true, null) > 0 || DownloadPreview.busy)
                search.text = "";
            return true;
        }
        if (event.key === Qt.Key_Delete) {
            v.targets.forEach(g => Downloads.remove(g));
            v.ticked = {};
        } else if (isEnter) {
            if (!c)
                return false;
            activate(c);
        } else if ((event.key === Qt.Key_Left || event.key === Qt.Key_Right) && search.text === "" && !add.field.activeFocus) {
            v.pickTab((v.tab + (event.key === Qt.Key_Right ? 1 : v.tabIds.length - 1)) % v.tabIds.length);
        } else if (event.modifiers & Qt.ControlModifier) {
            if (event.key === Qt.Key_Space && c)
                v.tick(c.gid);
            else if (event.key === Qt.Key_A)
                v.tickAll();
            else if (event.key === Qt.Key_N)
                add.field.forceActiveFocus();
            else if (event.key === Qt.Key_I && c)
                expandedGid = expandedGid === c.gid ? "" : c.gid;
            else if (event.key === Qt.Key_G)
                DownloadGrabs.grabLink(search.text !== "" ? search.text : DownloadAdd.clipText);
            else if (event.key === Qt.Key_E && c)
                startRelink(c);
            else if (!DownloadActions.key(event, c, v.targets))
                return false;
        } else {
            return false;
        }
        return true;
    }

    // Keys of the search field (isAdd false) and the add field (isAdd true)
    function onKey(event, isAdd: bool): void {
        const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        if (isAdd && isEnter) {
            submitAdd();
        } else if (isAdd && event.key === Qt.Key_Escape) {
            if (add.text !== "" || DownloadView.relinkGid !== "") {
                add.text = "";
                DownloadView.relinkGid = "";
            } else
                search.field.forceActiveFocus();
        } else if (act(event)) {
            // handled
        } else {
            const intent = Nav.read(event, true);
            if (intent === "down" || intent === "next")
                DownloadView.move(1);
            else if (intent === "up" || intent === "prev")
                DownloadView.move(-1);
            else if (event.key === Qt.Key_Escape) {
                if (showHelp)
                    showHelp = false;
                else if (search.text !== "")
                    search.text = "";
                else
                    root.closeRequested();
            } else
                return;
        }
        event.accepted = true;
    }

    function startRelink(c: var): void {
        if (c.state !== "failed") {
            Downloads.say("A new link is for a failed download: choose one first", true);
            return;
        }
        DownloadView.relinkGid = c.gid;
        add.text = DownloadAdd.clipText;
        add.field.forceActiveFocus();
        add.field.selectAll();
    }

    Binding {
        target: DownloadView
        property: "query"
        value: search.text
    }

    Component.onCompleted: {
        DownloadView.reset();
        DownloadAdd.readClip();
        DownloadQueue.loadGlobal();
        DownloadTorrent.next();
    }

    // A click on the gaps between things takes the keys back from the add field
    MouseArea {
        anchors.fill: parent
        onClicked: search.field.forceActiveFocus()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.pad
        spacing: root.gap

        DlHead {
            Layout.fillWidth: true
            Layout.preferredHeight: root.headH
            label: DownloadView.headLabel
            labelBad: Downloads.down || Downloads.noteIsError
            number: DownloadView.speedParts[0]
            unit: DownloadView.speedParts[1]
            speed: DownloadView.speedNow
            history: Downloads.speedHistory
            historyLength: Downloads.historyLength
            leftText: DownloadView.leftText
            statsText: DownloadView.statsText
            downText: "\u2193 " + DownloadQueue.limitLabel(Number(DownloadQueue.globalOpt["max-overall-download-limit"] || 0))
            upText: "\u2191 " + DownloadQueue.limitLabel(Number(DownloadQueue.globalOpt["max-overall-upload-limit"] || 0))
            parallelText: DownloadQueue.parallel() + "\u00d7"
            onDownLimit: DownloadQueue.cycleGlobal("max-overall-download-limit")
            onUpLimit: DownloadQueue.cycleGlobal("max-overall-upload-limit")
            onFewer: DownloadQueue.stepParallel(-1)
            onMore: DownloadQueue.stepParallel(1)
            onTipped: text => root.tip = text
        }

        DlTabs {
            Layout.fillWidth: true
            Layout.preferredHeight: root.barH
            labels: DownloadView.tabLabels
            selected: DownloadView.tab
            note: root.tip !== "" ? root.tip : (Object.keys(DownloadView.ticked).length > 0 ? Object.keys(DownloadView.ticked).length + " ticked" : "")
            tools: DownloadActions.tools
            helpOn: root.showHelp
            onPicked: index => DownloadView.pickTab(index)
            onHelpToggled: root.showHelp = !root.showHelp
            onTipped: text => root.tip = text
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: Qt.alpha(Tokens.text, 0.02)
                }
                GradientStop {
                    position: 0.15
                    color: Qt.alpha(Tokens.text, 0.14)
                }
                GradientStop {
                    position: 0.85
                    color: Qt.alpha(Tokens.text, 0.14)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(Tokens.text, 0.02)
                }
            }
        }

        // The list, the empty state and the sheets lie on top of each other and cross-fade
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: root.bodyH
            clip: true

            ListView {
                id: list

                anchors.fill: parent
                anchors.rightMargin: 6
                opacity: root.sheetOpen ? 0 : 1
                visible: opacity > 0.01 && (count > 0 || DownloadView.doneHidden > 0)
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                cacheBuffer: 300
                currentIndex: DownloadView.cursor
                onCurrentIndexChanged: if (currentIndex >= 0)
                    positionViewAtIndex(currentIndex, ListView.Contain)

                model: ScriptModel {
                    values: DownloadView.shown
                    objectProp: "gid"
                }

                Behavior on opacity { NumberAnimation { duration: Tokens.fadeMs } }

                // The finished ones, folded into one line at the end of the spine
                footer: DlFold {
                    width: list.width
                    count: DownloadView.doneHidden
                    onClicked: DownloadView.pickTab(4)
                }

                delegate: DlRow {
                    id: row

                    width: list.width
                    current: modelData.gid === DownloadView.chosen?.gid
                    picked: DownloadView.ticked[modelData.gid] === true
                    expanded: root.expandedGid === modelData.gid
                    caption: DownloadView.captionAt(index)
                    captionN: DownloadView.captionCount(index)
                    first: index === 0
                    last: index === list.count - 1 && DownloadView.doneHidden === 0
                    onClicked: ctrl => root.rowClicked(modelData.gid, ctrl)
                    onPauseClicked: Downloads.togglePause(modelData.gid)
                    onRetryClicked: Downloads.retry(modelData.gid)
                    onRelinkClicked: root.startRelink(modelData)
                    onOpenClicked: Downloads.open(modelData.gid)
                    onFolderClicked: Downloads.reveal(modelData.gid)
                    onCopyClicked: DownloadActions.copyLink(modelData.gid)
                    onRemoveClicked: Downloads.remove(modelData.gid)
                    onTipped: text => root.tip = text
                }
            }

            // A slim scroll indicator
            Rectangle {
                visible: list.visible && list.visibleArea.heightRatio < 0.999
                x: parent.width - 3
                y: list.visibleArea.yPosition * parent.height
                width: 3
                height: Math.max(20, list.visibleArea.heightRatio * parent.height)
                radius: 1.5
                color: Tokens.strongFill
            }

            DlEmpty {
                anchors.centerIn: parent
                visible: !root.sheetOpen && list.count === 0 && DownloadView.doneHidden === 0
                glyph: Downloads.down ? Icons.warning : (DownloadView.idle ? Icons.download : Icons.search)
                bad: Downloads.down || Downloads.message !== ""
                title: Downloads.message !== "" ? Downloads.message : (Downloads.down ? "aria2 is not running" : (DownloadView.idle ? "No downloads yet" : "Nothing matches"))
                hint: Downloads.down || Downloads.message !== "" ? "" : (DownloadView.idle ? "Paste a link below, or drop one on this card" : "Try another tab, or clear the search")
                button: Downloads.down ? "Start aria2" : ""
                onPressed: Downloads.startAria()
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

                Behavior on opacity { NumberAnimation { duration: Tokens.fadeMs } }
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

                Behavior on opacity { NumberAnimation { duration: Tokens.fadeMs } }
            }

            DlHelp {
                anchors.fill: parent
                opacity: root.showHelp ? 1 : 0
                visible: opacity > 0.01
                groups: DownloadKeys.groups

                Behavior on opacity { NumberAnimation { duration: Tokens.fadeMs } }
            }
        }

        DlExtra {
            visible: root.extraOn
            Layout.fillWidth: true
            Layout.preferredHeight: root.extraH
            mode: DownloadView.relinkGid !== "" ? "relink" : (add.field.activeFocus || add.text !== "" ? "typing" : "clip")
            relinkName: Downloads.rowMap[DownloadView.relinkGid]?.name ?? ""
            qualityText: DownloadGrabs.qualityDef().label
            clipText: DownloadAdd.clipText
            onQualityClicked: DownloadGrabs.cycleQuality()
            onClipClicked: DownloadAdd.pasteClipboard()
        }

        // The add field and the search
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.footH
            spacing: Tokens.spaceMd

            AddPill {
                id: add

                Layout.fillWidth: true
                Layout.preferredWidth: 3
                Layout.fillHeight: true
                placeholder: DownloadView.relinkGid !== "" ? "Paste the new link, or a copied cURL command" : "Paste a link, magnet or curl command"
                onKeyPressed: event => root.onKey(event, true)
            }
            SearchPill {
                id: search

                Layout.fillWidth: true
                Layout.preferredWidth: 2
                Layout.fillHeight: true
                placeholder: "Search"
                trailing: DownloadView.query.trim() !== "" ? String(DownloadView.shown.length) : ""
                onKeyPressed: event => root.onKey(event, false)
            }
        }
    }

    // Dropping a link, a file or text starts it
    DropArea {
        id: drop

        anchors.fill: parent
        onDropped: d => DownloadAdd.handleDrop(d)
    }

    DropVeil {
        anchors.fill: parent
        active: drop.containsDrag
        z: 20
    }
}

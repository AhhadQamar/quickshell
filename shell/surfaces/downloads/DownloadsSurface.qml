// The download center, over services/Downloads (aria2) and services/DownloadView.
// One wide card, like the old shell's: the speed big over a hill of the last minute, tabs with
// tool buttons, the list hung off a spine (a node per download, a caption per group; the row
// under the cursor shows a ruler and its actions). Two separate fields side by side at the
// bottom: the add bar and a search pill. As in the old panel the list holds the keyboard:
// plain keys act on downloads (see DownloadActions.plain), A goes to the add bar and / to the
// search, and Enter or Esc come back to the list. Shortcuts are listed by the "?" button or
// the ? key (see DlHelp).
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
    // Tall while something moves (the graph needs room), short when everything is still
    readonly property int headH: Downloads.running > 0 || DownloadView.speedNow > 0 ? 112 : 88
    readonly property int barH: 28
    // The add bar grows with a long link, up to a few lines
    readonly property int footH: Math.max(Tokens.searchH + 6, add.wantH)
    property bool showHelp: false
    // Open on a row (Enter, or a second click): its details show under it
    property string expandedGid: ""
    property string tip: ""
    readonly property bool sheetOpen: showHelp || DownloadPreview.open || DownloadTorrent.open
    // The line above the fields: the copied link on offer, or the quality while a link is written
    readonly property int extraH: 30
    readonly property bool extraOn: !sheetOpen && (add.field.activeFocus || add.text !== "" || DownloadAdd.clipText !== "")
    readonly property int chrome: pad * 2 + headH + barH + 1 + footH + gap * 4 + (extraOn ? extraH + gap : 0)
    readonly property int sheetMin: showHelp ? 404 : (DownloadTorrent.open ? 296 : (DownloadPreview.open ? 250 : 0))
    readonly property int bodyH: Math.max(sheetMin, Math.min(Math.max(130, list.contentHeight + 4), Math.max(130, Tokens.maxStageH - chrome)))

    focusItem: keys
    title: "Downloads"
    modal: false
    preferredWidth: 740
    preferredHeight: chrome + bodyH

    // Back to the list: it has the keyboard, and A or / go to the fields
    function leaveInput(): void {
        DownloadView.relinkGid = "";
        keys.forceActiveFocus();
    }

    // Enter in the add bar: add the link, or make it the new link of a failed download
    function submit(): void {
        const text = add.text;
        const gid = DownloadView.relinkGid;
        add.text = "";
        if (text.trim() !== "") {
            if (gid !== "")
                DownloadAdd.relink(gid, text);
            else
                DownloadAdd.addText(text, DownloadAdd.saveDir(), true, null);
            add.flash();
        }
        leaveInput();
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
        leaveInput();
    }

    // A key while the list has the keyboard
    function handleKey(event): void {
        const v = DownloadView;
        const k = event.key;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const c = v.chosen;
        event.accepted = true;
        if (DownloadTorrent.key(event) || DownloadPreview.key(event))
            return;
        if (k === Qt.Key_Escape) {
            if (showHelp)
                showHelp = false;
            else if (DownloadSchedule.actionLeft > 0)
                DownloadSchedule.cancelAction();
            else if (Object.keys(v.ticked).length > 0)
                v.ticked = {};
            else if (expandedGid !== "")
                expandedGid = "";
            else if (search.text !== "")
                search.text = "";
            else
                root.closeRequested();
            return;
        }
        if (showHelp) {
            showHelp = false;
            return;
        }
        if (ctrl) {
            if (k === Qt.Key_A)
                v.tickAll();
            else
                event.accepted = false;
            return;
        }
        if (k === Qt.Key_A) {
            v.relinkGid = "";
            add.field.forceActiveFocus();
        } else if (k === Qt.Key_Slash)
            search.field.forceActiveFocus();
        else if (k === Qt.Key_E)
            startRelink(c);
        else if (k === Qt.Key_Question || event.text === "?")
            showHelp = true;
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (c)
                expandedGid = expandedGid === c.gid ? "" : c.gid;
        } else if (!DownloadActions.plain(event, c, v.targets))
            event.accepted = false;
    }

    // The add bar: Enter adds and goes back to the list, Esc clears it and goes back
    function addKey(event): void {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            submit();
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape) {
            add.text = "";
            leaveInput();
            event.accepted = true;
        } else if (event.key === Qt.Key_Tab)
            event.accepted = DownloadAdd.cycleSave();
    }

    // The search: Enter keeps the filter and goes back to the list, Esc clears it and goes back
    function searchKey(event): void {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            leaveInput();
        } else if (event.key === Qt.Key_Escape) {
            search.text = "";
            leaveInput();
        } else if (event.key === Qt.Key_Down)
            DownloadView.move(1);
        else if (event.key === Qt.Key_Up)
            DownloadView.move(-1);
        else
            return;
        event.accepted = true;
    }

    function startRelink(c: var): void {
        if (!c || !c.relinkable) {
            Downloads.say("A new link is for a failed download with a link: choose one first", true);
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
    Binding {
        target: DownloadView
        property: "draft"
        value: add.text
    }

    Component.onCompleted: {
        DownloadView.reset();
        DownloadAdd.readClip();
        DownloadQueue.loadGlobal();
        DownloadTorrent.next();
    }

    // The list holds the keyboard
    Item {
        id: keys

        focus: true
        Keys.onPressed: event => root.handleKey(event)
    }

    // A click on the gaps between things hands the keys back to the list
    MouseArea {
        anchors.fill: parent
        onClicked: root.leaveInput()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.pad
        spacing: root.gap

        DlHead {
            Layout.fillWidth: true
            Layout.preferredHeight: root.headH
            label: root.tip !== "" ? root.tip : DownloadView.headLabel
            labelBad: Downloads.down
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

            DlToast {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: Tokens.spaceSm
                z: 10
                maxWidth: parent.width - 40
                text: Downloads.note
                bad: Downloads.noteIsError
            }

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
            folders: DownloadAdd.saveLabels
            folderPick: DownloadAdd.savePick
            onFolderClicked: i => DownloadAdd.savePick = i
            clipText: DownloadAdd.clipText
            onQualityClicked: DownloadGrabs.cycleQuality()
            onClipClicked: {
                DownloadAdd.pasteClipboard();
                root.leaveInput();
            }
        }

        // The add bar and the search: two pills side by side
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.footH
            spacing: Tokens.spaceMd

            AddBar {
                id: add

                Layout.fillWidth: true
                Layout.preferredWidth: 3
                Layout.fillHeight: true
                placeholder: DownloadView.relinkGid !== "" ? "Paste the new link, or a copied cURL command" : "Paste a link, magnet or curl command"
                relink: DownloadView.relinkGid !== ""
                onKeyPressed: event => root.addKey(event)
            }
            DlSearch {
                id: search

                Layout.fillWidth: true
                Layout.preferredWidth: 2
                Layout.fillHeight: true
                trailing: DownloadView.filterText !== "" ? DownloadView.shown.length + " found" : ""
                onKeyPressed: event => root.searchKey(event)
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

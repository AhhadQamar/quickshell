// The system updater: Updates (the flake inputs that moved, and after a preview the packages that
// would change), Generations (switch back to one, delete old ones) and Log (the build or switch
// output). State and actions are services/Updater; this file is the interface.
//   Keys: r check   p preview   a apply   t test   b boot   c cancel   (apply, boot, switch and
//   delete ask for a second press)  1 2 3 or left / right change tab  up / down pick a row
//   Enter switches to the picked generation, Delete removes it  ? help  Esc closes
// A build or a switch brings you to the Log by itself.
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property var up: Updater
    readonly property var meta: UpdaterMeta
    property bool showHelp: false
    property int tab: 0
    property int cursorU: 0
    property int cursorG: 0
    readonly property int pad: Tokens.panelPad
    readonly property var tabs: ["Updates", "Generations", "Log"]

    // What the Updates list shows: the inputs that moved, then, after a preview, the packages
    readonly property var updateRows: {
        const rows = up.changes.map(c => ({
                    "title": c.name,
                    "detail": c.from + " → " + c.to,
                    "tag": c.days > 0 ? c.days + " d" : "",
                    "dot": true
                }));
        for (const r of up.diff)
            rows.push({
                "title": r.name,
                "detail": r.change,
                "tag": r.size,
                "tone": r.kind === "add" ? "ok" : (r.kind === "rem" ? "bad" : "")
            });
        return rows;
    }
    readonly property var genRows: meta.generations.map(g => ({
                "title": "#" + g.id + "  " + Qt.formatDateTime(new Date(g.time), "d MMM, h:mm"),
                "detail": NixParse.age(g.time) + " · " + g.version + (g.kernel !== "" ? " · " + g.kernel : ""),
                "tag": g.current ? "current" : (g.running ? "running" : ""),
                "tone": g.current ? "ok" : ""
            }))
    readonly property var shortcuts: UpdaterView.shortcuts

    title: "System updates"
    preferredWidth: Tokens.stageW
    // As tall as what it holds (the log has a fixed height)
    preferredHeight: Math.min(Tokens.maxStageH - 80, col.implicitHeight + 2 * root.pad)
    focusItem: keys
    // Modal, so it keeps the keyboard and a click outside closes it. Once a build is under way
    // it stays open beside your work instead, for as long as it is open.
    property bool longRun: up.phase === "building" || up.phase === "applying"
    property bool stays: false
    modal: !stays
    onLongRunChanged: if (longRun)
        stays = true

    Component.onCompleted: {
        stays = longRun;
        meta.refresh();
    }

    // The lists shrink (a generation deleted, an update applied): keep the pick on a row
    onUpdateRowsChanged: cursorU = Math.max(0, Math.min(updateRows.length - 1, cursorU))
    onGenRowsChanged: cursorG = Math.max(0, Math.min(genRows.length - 1, cursorG))

    Connections {
        target: Updater

        // A build or a switch is followed in the log
        function onPhaseChanged(): void {
            if (Updater.phase === "building" || Updater.phase === "applying")
                root.tab = 2;
        }
    }

    function action(id: string): void {
        if (id === "check")
            up.check(false);
        else if (id === "cancel")
            up.cancel();
        else if (id === "preview")
            up.preview();
        else if (id === "test")
            up.tryOut();
        else if (id === "boot")
            up.bootNext();
        else if (id === "apply")
            up.apply();
        else if (id === "reboot")
            up.reboot();
        else if (id === "switchto" && genPick())
            up.rollback(genPick().id);
        else if (id === "delete" && genPick() && !genPick().current)
            up.deleteGen(genPick().id);
        else if (id === "older")
            up.collect();
        else if (id === "all")
            up.deleteAll();
        else if (id === "copy")
            up.copyLog();
    }

    function genPick(): var {
        return meta.generations[cursorG] ?? null;
    }

    function move(d: int): void {
        if (tab === 0)
            cursorU = Math.max(0, Math.min(updateRows.length - 1, cursorU + d));
        else if (tab === 1)
            cursorG = Math.max(0, Math.min(genRows.length - 1, cursorG + d));
    }

    function handleKey(event): void {
        const k = event.key;
        // Moving about may repeat; anything that does something must not (a held "a" would
        // arm and then run the switch)
        if (event.isAutoRepeat && k !== Qt.Key_Up && k !== Qt.Key_Down && k !== Qt.Key_J && k !== Qt.Key_K) {
            event.accepted = true;
            return;
        }
        const intent = Nav.read(event, false);
        const plain = Nav.plain(event);
        event.accepted = true;
        if (intent === "help")
            showHelp = !showHelp;
        else if (showHelp)
            showHelp = false;
        else if (intent === "up")
            move(-1);
        else if (intent === "down")
            move(1);
        else if (intent === "left")
            tab = (tab + 2) % 3;
        else if (intent === "right")
            tab = (tab + 1) % 3;
        else if (intent === "accept" && tab === 1)
            action("switchto");
        else if (plain && k === Qt.Key_Delete && tab === 1)
            action("delete");
        else if (plain && k >= Qt.Key_1 && k <= Qt.Key_3)
            tab = k - Qt.Key_1;
        else if (plain && k === Qt.Key_R)
            action("check");
        else if (plain && k === Qt.Key_P)
            action("preview");
        else if (plain && k === Qt.Key_A)
            action("apply");
        else if (plain && k === Qt.Key_T)
            action("test");
        else if (plain && k === Qt.Key_B)
            action("boot");
        else if (plain && k === Qt.Key_C)
            action("cancel");
        else
            event.accepted = false;
    }

    Item {
        id: keys

        anchors.fill: parent
        Keys.onPressed: event => root.handleKey(event)
    }

    ColumnLayout {
        id: col

        x: root.pad
        y: root.pad
        width: parent.width - 2 * root.pad
        spacing: Tokens.spaceMd

        PanelHeader {
            title: "System updates"
            status: up.lastChecked !== "" ? "Checked " + up.lastChecked : ""
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            TextButton {
                compact: true
                text: up.cancellable ? "Cancel" : "Check"
                danger: up.cancellable
                onClicked: root.action(up.cancellable ? "cancel" : "check")
            }
        }

        GlassTabs {
            labels: root.tabs
            selected: root.tab
            onPicked: i => root.tab = i
        }

        // Always on Updates; elsewhere only while there is something to follow
        UpHero {
            visible: !root.showHelp && (root.tab === 0 || up.busy || up.error !== "")
            reveal: root.reveal
            mode: UpdaterView.mode
            title: UpdaterView.headline
            detail: UpdaterView.subline
            progress: up.busy ? UpdaterProgress.progress : -1
        }

        // The stages of a running build, on every tab but the log (which shows it all)
        Card {
            visible: !root.showHelp && UpdaterView.staged && root.tab !== 2
            reveal: root.reveal
            at: 1

            BuildSteps {
                Layout.fillWidth: true
                Layout.margins: Tokens.spaceSm
                steps: UpdaterView.steps
                current: UpdaterView.stage
                line: UpdaterView.nowLine
            }
        }

        ShortcutSheet {
            visible: root.showHelp
            shortcuts: root.shortcuts
        }

        // ---- Updates ----
        ColumnLayout {
            visible: !root.showHelp && root.tab === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Tokens.spaceMd

            UpStats {
                Layout.fillWidth: true
                visible: !up.busy && UpdaterView.facts.length > 0 && UpdaterView.notices.length < 3  // room is short then
                stats: UpdaterView.facts
            }
            Repeater {
                model: UpdaterView.notices

                UpNotice {
                    required property var modelData

                    text: modelData.text
                    bad: modelData.bad === true
                    action: up.busy ? "" : (modelData.action ?? "")
                    armed: up.armed === "reboot"
                    onTriggered: root.action("reboot")
                }
            }
            // How long each input has been waiting, then what would change
            Card {
                visible: root.updateRows.length > 0
                reveal: root.reveal
                at: 1
                gap: Tokens.spaceMd

                AgeRuler {
                    Layout.fillWidth: true
                    visible: up.available
                    marks: up.changes.map(c => ({
                                "days": c.days,
                                "name": c.name
                            }))
                    selected: root.cursorU < up.changes.length ? root.cursorU : -1
                    onPicked: index => root.cursorU = index
                }
                UpList {
                    Layout.fillWidth: true
                    // Fewer rows when notices take the room
                    Layout.preferredHeight: Math.min(UpdaterView.staged || UpdaterView.notices.length > 1 ? 3 : 6, root.updateRows.length) * rowHeight
                    rows: root.updateRows
                    cursor: root.cursorU
                    reveal: root.reveal
                    onHoverIndex: index => root.cursorU = index
                    onPicked: index => root.cursorU = index
                }
            }
            RowLayout {
                Layout.fillWidth: true

                UpActions {
                    actions: [
                    {
                        "id": "preview",
                        "label": "Preview",
                        "enabled": !up.busy
                    },
                    {
                        "id": "test",
                        "label": "Test",
                        "enabled": !up.busy
                    }
                    ]
                    onTriggered: id => root.action(id)
                }
                Item {
                    Layout.fillWidth: true
                }
                UpActions {
                    actions: [
                    {
                        "id": "boot",
                        "label": "On next boot",
                        "enabled": !up.busy,
                        "armed": up.armed === "boot"
                    },
                    {
                        "id": "apply",
                        "label": "Apply now",
                        "kind": "primary",
                        "enabled": !up.busy,
                        "armed": up.armed === "apply"
                    }
                    ]
                    onTriggered: id => root.action(id)
                }
            }
        }

        // ---- Generations ----
        ColumnLayout {
            visible: !root.showHelp && root.tab === 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Tokens.spaceMd

            Card {
                reveal: root.reveal
                at: 1
                gap: Tokens.spaceMd

                // When each was built, on the same ruler as the pending updates
                AgeRuler {
                    Layout.fillWidth: true
                    visible: meta.generations.length > 0
                    marks: meta.generations.map(g => ({
                                "name": "#" + g.id,
                                "days": Math.max(0, Math.floor((Date.now() - g.time) / 86400000))
                            }))
                    selected: root.cursorG
                    onPicked: index => root.cursorG = index
                }

                UpList {
                    Layout.fillWidth: true
                    // A row fewer than it might, to make room for the ruler
                    Layout.preferredHeight: Math.max(1, Math.min(6, root.genRows.length)) * rowHeight
                    rows: root.genRows
                    cursor: root.cursorG
                    reveal: root.reveal
                    empty: "No generations found."
                    onHoverIndex: index => root.cursorG = index
                    onPicked: index => root.cursorG = index
                }
            }
            // Why there is nothing to do with the picked row
            Caption {
                visible: !!root.genPick() && root.genPick().current
                text: "Running now. Pick an older one to switch or delete."
            }
            RowLayout {
                Layout.fillWidth: true

                UpActions {
                    actions: [
                    {
                        "id": "delete",
                        "label": "Delete",
                        "enabled": !up.busy && !!root.genPick() && !root.genPick().current,
                        "armed": !!root.genPick() && up.armed === "del:" + root.genPick().id
                    },
                    {
                        "id": "older",
                        "label": "Delete over " + Config.generationKeepDays + " days old",
                        "enabled": !up.busy && meta.removable > 0,
                        "armed": up.armed === "clean"
                    },
                    {
                        "id": "all",
                        "label": "Delete all old",
                        "enabled": !up.busy && meta.removable > 0,
                        "armed": up.armed === "all"
                    }
                    ]
                    onTriggered: id => root.action(id)
                }
                Item {
                    Layout.fillWidth: true
                }
                UpActions {
                    actions: [
                    {
                        "id": "switchto",
                        "label": "Switch to",
                        "kind": "primary",
                        "enabled": !up.busy && !!root.genPick() && !root.genPick().current,
                        "armed": !!root.genPick() && up.armed === "roll:" + root.genPick().id
                    }
                    ]
                    onTriggered: id => root.action(id)
                }
            }
        }

        // ---- Log ----
        ColumnLayout {
            visible: !root.showHelp && root.tab === 2
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Tokens.spaceMd

            Card {
                reveal: root.reveal
                at: 1

                UpLog {
                    Layout.fillWidth: true
                    Layout.margins: Tokens.spaceSm
                    Layout.preferredHeight: 300
                    lines: up.logLines
                }
            }
            UpActions {
                Layout.alignment: Qt.AlignRight
                actions: [
                    {
                        "id": "copy",
                        "label": "Copy log",
                        "enabled": up.logLines.length > 0
                    }
                ]
                onTriggered: id => root.action(id)
            }
        }
    }
}

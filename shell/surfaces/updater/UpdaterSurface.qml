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
    // Heads-up lines under the summary
    readonly property var heads: {
        const h = [];
        if (meta.rebootPending)
            h.push("Reboot needed: the running kernel is not the installed one.");
        else if (meta.bootDiffers)
            h.push("The next boot differs from the system running now.");
        if (up.kernelChange)
            h.push("The preview has a new kernel.");
        if (meta.dirtyFiles > 0)
            h.push(meta.dirtyFiles + " uncommitted " + (meta.dirtyFiles === 1 ? "file" : "files") + " in the flake.");
        if (meta.failedUnits > 0)
            h.push(meta.failedUnits + " failed " + (meta.failedUnits === 1 ? "unit" : "units") + ": " + meta.failedNames.slice(0, 3).join(", "));
        if (up.skipped !== "")
            h.push("Last scheduled check skipped: " + up.skipped + ".");
        return h;
    }
    readonly property var shortcuts: [
        {
            "k": ["R"],
            "d": "Check for updates"
        },
        {
            "k": ["P"],
            "d": "Preview the packages that change"
        },
        {
            "k": ["A", "B"],
            "d": "Apply, or make it the next boot (twice)"
        },
        {
            "k": ["T"],
            "d": "Try it without making it the boot default"
        },
        {
            "k": ["C"],
            "d": "Cancel a check or a build"
        },
        {
            "k": ["1", "–", "3"],
            "d": "Updates, Generations, Log"
        },
        Nav.rowUpDown("Pick a row"),
        {
            "k": ["Enter"],
            "d": "Switch to the generation (twice)"
        },
        {
            "k": ["Del"],
            "d": "Delete the generation (twice)"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]

    title: "System updates"
    preferredWidth: Tokens.stageW
    // As tall as what it holds (the log has a fixed height)
    preferredHeight: Math.min(Tokens.maxStageH - 80, col.implicitHeight + 2 * root.pad)
    focusItem: keys

    Component.onCompleted: meta.refresh()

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
            status: up.summary
            statusColor: up.error !== "" ? Tokens.critical : (up.busy ? Tokens.accent : Tokens.dim)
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

        // The ruler: how far a build is, or a quiet line (the Updates tab has its own, when idle)
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 12
            visible: root.tab !== 0 || up.busy || up.error !== ""

            ProgressRule {
                anchors.fill: parent
                visible: up.busy && UpdaterProgress.progress >= 0
                value: Math.max(0, UpdaterProgress.progress)
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 1
                color: up.error !== "" ? Qt.alpha(Tokens.critical, 0.6) : Tokens.outline
                visible: !(up.busy && UpdaterProgress.progress >= 0)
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

            // What is pending and how long it has been waiting, then the ruler of their ages
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Tokens.spaceSm

                Label {
                    Layout.fillWidth: true
                    text: up.busy ? up.summary : (up.available ? up.count + (up.count === 1 ? " input behind" : " inputs behind") : "Up to date")
                    font.pixelSize: Tokens.fsTitle
                    font.weight: Font.DemiBold
                }
                Caption {
                    text: up.previewed ? up.upgraded + " up  ·  " + up.added + " new  ·  " + up.removed + " gone" : (up.lastChecked !== "" ? "Checked " + up.lastChecked : "Not checked yet")
                }
            }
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

            Repeater {
                model: root.heads

                Label {
                    required property string modelData

                    Layout.fillWidth: true
                    text: modelData
                    wrapMode: Text.Wrap
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
            }
            UpList {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(1, Math.min(7, root.updateRows.length)) * rowHeight
                rows: root.updateRows
                cursor: root.cursorU
                reveal: root.reveal
                empty: up.busy ? "" : (up.lastChecked !== "" ? "Nothing to update" : "Press R to check for updates.")
                onHoverIndex: index => root.cursorU = index
                onPicked: index => root.cursorU = index
            }
            UpActions {
                Layout.alignment: Qt.AlignRight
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
                    },
                    {
                        "id": "boot",
                        "label": "Boot",
                        "enabled": !up.busy,
                        "armed": up.armed === "boot"
                    },
                    {
                        "id": "apply",
                        "label": "Apply",
                        "kind": "primary",
                        "enabled": !up.busy,
                        "armed": up.armed === "apply"
                    },
                    {
                        "id": "reboot",
                        "label": "Reboot",
                        "enabled": meta.rebootPending && !up.busy,
                        "armed": up.armed === "reboot"
                    }
                ]
                onTriggered: id => root.action(id)
            }
        }

        // ---- Generations ----
        ColumnLayout {
            visible: !root.showHelp && root.tab === 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Tokens.spaceMd

            UpList {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(1, Math.min(8, root.genRows.length)) * rowHeight
                rows: root.genRows
                cursor: root.cursorG
                reveal: root.reveal
                empty: "No generations found."
                onHoverIndex: index => root.cursorG = index
                onPicked: index => root.cursorG = index
            }
            UpActions {
                Layout.alignment: Qt.AlignRight
                actions: [
                    {
                        "id": "switchto",
                        "label": "Switch to",
                        "kind": "primary",
                        "enabled": !up.busy && !!root.genPick() && !root.genPick().current,
                        "armed": !!root.genPick() && up.armed === "roll:" + root.genPick().id
                    },
                    {
                        "id": "delete",
                        "label": "Delete",
                        "enabled": !up.busy && !!root.genPick() && !root.genPick().current,
                        "armed": !!root.genPick() && up.armed === "del:" + root.genPick().id
                    },
                    {
                        "id": "older",
                        "label": "Remove older than " + Config.generationKeepDays + " days",
                        "enabled": !up.busy && meta.removable > 0,
                        "armed": up.armed === "clean"
                    },
                    {
                        "id": "all",
                        "label": "Delete all but current",
                        "enabled": !up.busy && meta.removable > 0,
                        "armed": up.armed === "all"
                    }
                ]
                onTriggered: id => root.action(id)
            }
        }

        // ---- Log ----
        ColumnLayout {
            visible: !root.showHelp && root.tab === 2
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Tokens.spaceMd

            UpLog {
                Layout.fillWidth: true
                Layout.preferredHeight: 300
                lines: up.logLines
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

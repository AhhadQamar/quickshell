// The notification centre: the log, newest first and grouped by app, with a button to
// clear it and one for do not disturb. A notification can be dismissed, its buttons
// pressed, and a code or a link in it copied or opened; an app's whole group can be
// cleared at once. Opening it marks everything read (the server does that).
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
    readonly property var rows: {
        const order = [];
        const by = Object.create(null);
        for (const n of entries) {
            if (by[n.appName] === undefined) {
                by[n.appName] = [];
                order.push(n.appName);
            }
            by[n.appName].push(n);
        }
        const out = [];
        for (const name of order) {
            out.push({
                "header": true,
                "key": "h:" + name,
                "appName": name,
                "count": by[name].length
            });
            for (const n of by[name])
                out.push(n);
        }
        return out;
    }
    readonly property int freshCount: entries.filter(n => n.time > NotificationServer.newSince).length
    property bool showHelp: false
    // Ticks once a minute so "5m" stays right
    property date now: new Date()

    readonly property var shortcuts: [
        Nav.rowUpDown("Scroll"),
        {
            "k": ["D"],
            "d": "Do not disturb on / off"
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
    preferredHeight: Math.min(520, Math.max(240, Tokens.panelPad * 2 + Tokens.headerH + ruler.implicitHeight + Tokens.spaceMd + Tokens.spaceLg + list.contentHeight))

    // The server keeps the unread count and silences toasts while the centre is open
    Component.onCompleted: NotificationServer.openCenter()
    Component.onDestruction: {
        NotificationServer.closeCenter();
        NotificationServer.panelGone();
    }

    Keys.onPressed: event => {
        const intent = Nav.read(event, false);
        if (intent === "help")
            showHelp = !showHelp;
        else if (showHelp || !Nav.plain(event))
            return;
        else if (intent === "down" || intent === "next")
            list.flick(0, -900);
        else if (intent === "up" || intent === "prev")
            list.flick(0, 900);
        else if (event.key === Qt.Key_D)
            NotificationServer.toggleDnd();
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
            status: NotificationServer.doNotDisturb ? "Do not disturb" : (root.freshCount > 0 ? root.freshCount + " new" : String(root.entries.length))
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
            ColumnLayout {
                anchors.centerIn: parent
                visible: !root.showHelp && root.entries.length === 0
                spacing: Tokens.spaceMd

                GlyphSlot {
                    Layout.alignment: Qt.AlignHCenter
                    size: 28
                    tone: Tokens.dim
                    glyph: Component {
                        BellGlyph {
                            dnd: NotificationServer.doNotDisturb
                        }
                    }
                }
                Label {
                    text: NotificationServer.doNotDisturb ? "Do not disturb is on" : "All caught up"
                    color: Tokens.dim
                }
            }

            ListView {
                id: list

                anchors.fill: parent
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01 && root.entries.length > 0
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                model: root.rows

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

                            RowLayout {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: Tokens.spaceMd
                                anchors.rightMargin: Tokens.spaceMd
                                anchors.bottomMargin: 2
                                spacing: Tokens.spaceMd

                                Caption {
                                    text: cell.modelData.appName
                                    color: Tokens.text
                                }
                                Caption {
                                    text: cell.modelData.count
                                }
                                Item {
                                    Layout.fillWidth: true
                                }
                                Label {
                                    text: "Clear"
                                    color: clearHover.hovered ? Tokens.text : Tokens.dim
                                    font.pixelSize: Tokens.fsChip

                                    HoverHandler {
                                        id: clearHover

                                        cursorShape: Qt.PointingHandCursor
                                    }
                                    TapHandler {
                                        onTapped: NotificationServer.clearApp(cell.modelData.appName)
                                    }
                                }
                            }
                        }
                    }

                    // One notification: new ones carry the accent wash, critical ones a red one;
                    // the close button takes the place of the age while the pointer is over it
                    Component {
                        id: card

                        Item {
                            id: note

                            readonly property var e: cell.modelData
                            readonly property string code: NotificationText.codeOf(e)
                            readonly property string link: NotificationText.linkOf(e)
                            readonly property bool fresh: e.time > NotificationServer.newSince
                            // Set when it is dismissed: it fades and folds away, then is removed
                            property bool leaving: false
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

                            Timer {
                                id: gone

                                interval: Tokens.moveMs
                                onTriggered: NotificationServer.dismissEntries([note.e])
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: Tokens.rowR
                                color: hov.hovered ? Tokens.hoverFill : "transparent"

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Tokens.fadeMs
                                    }
                                }
                            }
                            WashHighlight {
                                anchors.fill: parent
                                visible: note.fresh || note.e.critical
                                tint: note.e.critical ? Tokens.critical : Tokens.accent
                                strength: note.e.critical ? 0.16 : 0.09
                            }

                            // Not a MouseArea: the close button would take the hover from it
                            HoverHandler {
                                id: hov
                            }

                            NoteBody {
                                id: content

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 10
                                anchors.leftMargin: 12
                                icon: NotificationText.iconSource(note.e)
                                letter: NotificationText.initial(note.e.appName)
                                age: hov.hovered ? "" : NotificationText.ago(note.e.time, root.now)
                                summary: note.e.summary
                                body: note.e.body
                                critical: note.e.critical
                                hasExtra: note.e.actions.length > 0 || note.code !== "" || note.link !== ""

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: Tokens.spaceSm

                                    Repeater {
                                        model: note.e.ref ? note.e.actions : []

                                        delegate: Pill {
                                            required property var modelData

                                            text: modelData.text
                                            onClicked: NotificationServer.invokeAction(note.e, modelData.id)
                                        }
                                    }
                                    Pill {
                                        visible: note.code !== ""
                                        text: "Copy " + note.code
                                        onClicked: Quickshell.execDetached(["wl-copy", note.code])
                                    }
                                    Pill {
                                        visible: note.link !== ""
                                        text: "Open link"
                                        onClicked: Quickshell.execDetached(["xdg-open", note.link])
                                    }
                                }
                            }

                            Chip {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 10
                                size: 22
                                opacity: hov.hovered ? 1 : 0
                                visible: opacity > 0.01
                                onClicked: {
                                    note.leaving = true;
                                    gone.start();
                                }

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

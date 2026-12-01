// The notification centre: the log, newest first, with a button to clear it and one for
// do not disturb. A notification can be dismissed, its buttons pressed, and a code or
// a link in it copied or opened. Opening it marks everything read (the server does that).
// The panel is as tall as its notifications (up to a limit) and a dismissed one folds away.
//
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    // Snoozed entries stay out of the list until they wake
    readonly property var entries: NotificationServer.history.filter(n => !(n.snoozeUntil > 0))
    property bool showHelp: false
    // Ticks once a minute so "5m" stays right
    property date now: new Date()

    readonly property var shortcuts: [
        {
            "k": ["↑", "↓"],
            "d": "Scroll"
        },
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
    preferredHeight: Math.min(520, Math.max(240, Tokens.panelPad * 2 + Tokens.headerH + Tokens.spaceLg + list.contentHeight))

    // The server keeps the unread count and silences toasts while the centre is open
    Component.onCompleted: NotificationServer.openCenter()
    Component.onDestruction: {
        NotificationServer.closeCenter();
        NotificationServer.panelGone();
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_D)
            NotificationServer.toggleDnd();
        else if (event.key === Qt.Key_C)
            NotificationServer.clearHistory();
        else if (event.key === Qt.Key_Question)
            showHelp = !showHelp;
        else if (event.key === Qt.Key_Down)
            list.flick(0, -900);
        else if (event.key === Qt.Key_Up)
            list.flick(0, 900);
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
            status: NotificationServer.doNotDisturb ? "Do not disturb" : String(root.entries.length)
            statusColor: NotificationServer.doNotDisturb ? Tokens.accent : Tokens.dim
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

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg

            Label {
                anchors.centerIn: parent
                visible: !root.showHelp && root.entries.length === 0
                text: "Nothing new"
                color: Tokens.dim
            }

            ListView {
                id: list

                anchors.fill: parent
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01 && root.entries.length > 0
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: root.entries

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                delegate: Rectangle {
                    id: card

                    required property int index
                    required property var modelData
                    readonly property var e: modelData
                    readonly property string code: NotificationText.codeOf(e)
                    readonly property string link: NotificationText.linkOf(e)
                    readonly property bool fresh: e.time > NotificationServer.newSince
                    // Set when it is dismissed: it fades and folds away, then is removed
                    property bool leaving: false
                    // This card's own entrance, a little later for each one
                    readonly property real appear: Math.max(0, Math.min(1, (root.reveal - 0.22 - Math.min(index, 6) * 0.05) / 0.3))

                    width: list.width
                    height: leaving ? 0 : content.implicitHeight + 20
                    opacity: leaving ? 0 : appear
                    clip: true
                    radius: Tokens.rowR
                    color: fresh ? Tokens.rowFill : (area.containsMouse ? Tokens.hoverFill : "transparent")
                    border.width: 1
                    border.color: e.critical ? Tokens.critical : (fresh ? Tokens.accent : "transparent")
                    transform: Translate {
                        y: (1 - card.appear) * 8
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Tokens.fadeMs
                        }
                    }
                    Behavior on height {
                        enabled: card.leaving

                        NumberAnimation {
                            duration: Tokens.moveMs
                            easing.type: Tokens.easeMove
                        }
                    }
                    Behavior on opacity {
                        enabled: card.leaving

                        NumberAnimation {
                            duration: Tokens.fadeMs
                        }
                    }

                    Timer {
                        id: gone

                        interval: Tokens.moveMs
                        onTriggered: NotificationServer.dismissEntries([card.e])
                    }

                    RowLayout {
                        id: content

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        anchors.leftMargin: 12
                        spacing: 12

                        // The picture, or the app's first letter
                        Rectangle {
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            radius: 15
                            color: Tokens.fill
                            border.width: 1
                            border.color: Tokens.outline

                            IconImage {
                                id: pic

                                anchors.centerIn: parent
                                implicitSize: 22
                                source: NotificationText.iconSource(card.e)
                                visible: source !== "" && status !== Image.Error
                            }
                            Label {
                                anchors.centerIn: parent
                                visible: !pic.visible
                                text: NotificationText.initial(card.e.appName)
                                color: Tokens.dim
                                font.weight: Font.DemiBold
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Tokens.spaceMd

                                Label {
                                    Layout.fillWidth: true
                                    text: card.e.summary
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }
                                Label {
                                    text: card.e.appName + " · " + NotificationText.ago(card.e.time, root.now)
                                    color: Tokens.dim
                                    font.pixelSize: Tokens.fsChip
                                }
                            }

                            Label {
                                visible: card.e.body !== ""
                                Layout.fillWidth: true
                                text: card.e.body
                                color: Tokens.dim
                                font.pixelSize: Tokens.fsMeta
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                            }

                            Flow {
                                visible: card.e.actions.length > 0 || card.code !== "" || card.link !== ""
                                Layout.fillWidth: true
                                Layout.topMargin: 2
                                spacing: Tokens.spaceSm

                                Repeater {
                                    model: card.e.ref ? card.e.actions : []

                                    delegate: Pill {
                                        required property var modelData

                                        text: modelData.text
                                        onClicked: NotificationServer.invokeAction(card.e, modelData.id)
                                    }
                                }
                                Pill {
                                    visible: card.code !== ""
                                    text: "Copy " + card.code
                                    onClicked: Quickshell.execDetached(["wl-copy", card.code])
                                }
                                Pill {
                                    visible: card.link !== ""
                                    text: "Open link"
                                    onClicked: Quickshell.execDetached(["xdg-open", card.link])
                                }
                            }
                        }

                        Chip {
                            Layout.alignment: Qt.AlignTop
                            size: 22
                            onClicked: {
                                card.leaving = true;
                                gone.start();
                            }

                            glyph: Component {
                                CloseGlyph {}
                            }
                        }
                    }

                    MouseArea {
                        id: area

                        anchors.fill: parent
                        z: -1
                        hoverEnabled: true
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

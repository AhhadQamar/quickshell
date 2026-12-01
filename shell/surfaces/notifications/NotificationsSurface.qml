// The notification centre: the log, newest first, with a button to clear it and one for
// do not disturb. A notification can be dismissed, its buttons pressed, and a code or
// a link in it copied or opened. Opening it marks everything read (the server does that).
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
    preferredHeight: Tokens.stageH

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
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        anchors.topMargin: 20
        anchors.bottomMargin: 16
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            spacing: Tokens.spaceMd

            Label {
                text: "Notifications"
                font.pixelSize: Tokens.fsTitle
                font.weight: Font.DemiBold
            }
            Caption {
                Layout.alignment: Qt.AlignVCenter
                text: NotificationServer.doNotDisturb ? "Do not disturb" : (root.entries.length + "")
                color: NotificationServer.doNotDisturb ? Tokens.accent : Tokens.dim
            }
            Item {
                Layout.fillWidth: true
            }
            Chip {
                size: 26
                icon: NotificationServer.doNotDisturb ? Icons.bellOff : Icons.bell
                active: NotificationServer.doNotDisturb
                onClicked: NotificationServer.toggleDnd()
            }
            Chip {
                size: 26
                icon: Icons.trash
                dimmed: root.entries.length === 0
                onClicked: NotificationServer.clearHistory()
            }
            Chip {
                size: 26
                text: "?"
                active: root.showHelp
                onClicked: root.showHelp = !root.showHelp
            }
        }

        ShortcutSheet {
            visible: root.showHelp
            Layout.topMargin: Tokens.spaceXl
            shortcuts: root.shortcuts
        }

        Label {
            visible: !root.showHelp && root.entries.length === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 90
            text: "Nothing new"
            color: Tokens.dim
        }

        ListView {
            id: list

            visible: !root.showHelp && root.entries.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model: root.entries

            delegate: Rectangle {
                id: card

                required property var modelData
                readonly property var e: modelData
                readonly property string code: NotificationText.codeOf(e)
                readonly property string link: NotificationText.linkOf(e)
                readonly property bool fresh: e.time > NotificationServer.newSince

                width: list.width
                height: content.implicitHeight + 20
                radius: Tokens.rowR
                color: fresh ? Tokens.rowFill : (area.containsMouse ? Tokens.hoverFill : "transparent")
                border.width: 1
                border.color: e.critical ? Tokens.critical : (fresh ? Tokens.accent : "transparent")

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
                        icon: Icons.close
                        onClicked: NotificationServer.dismissEntries([card.e])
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
    }
}

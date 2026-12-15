// The Inbox panel: quick capture into your Obsidian vault, hanging from the bar like the others. Type a thought and
// press Enter. The three chips in the header choose where it goes: Note (a new note in the Inbox folder, titled by its
// first line), Daily (a line added to today's daily note) or Task (a "- [ ]" line). Under the box are your most recent
// notes; a click opens one in Obsidian. What you type is kept if you close the panel (services/Inbox).
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    property bool showHelp: false
    readonly property int boxH: Math.max(76, Math.min(200, input.contentHeight + 28))

    readonly property var shortcuts: [
        {
            "k": ["↵"],
            "d": "Save"
        },
        {
            "k": ["Ctrl", "↵"],
            "d": "Save and open in Obsidian"
        },
        {
            "k": ["Shift", "↵"],
            "d": "New line"
        },
        {
            "k": ["Tab"],
            "d": "Note, Daily, Task (Shift+Tab goes back)"
        },
        {
            "k": ["Ctrl", "1", "–", "3"],
            "d": "A mode"
        },
        {
            "k": ["Ctrl", "N", "P"],
            "d": "Pick a recent note"
        },
        {
            "k": ["Ctrl", "O"],
            "d": "Open the picked note"
        },
        {
            "k": ["Esc"],
            "d": "Close (what you typed is kept)"
        }
    ]

    function save(andOpen: bool): void {
        if (Inbox.submit(andOpen))
            root.closeRequested();
    }

    focusItem: input
    title: "Inbox"
    modal: true
    preferredWidth: Tokens.stageW
    preferredHeight: col.implicitHeight + 2 * Tokens.panelPad

    Component.onCompleted: {
        Inbox.refresh();
        input.text = Inbox.draft;
        input.selectAll();
    }

    Connections {
        function onDraftChanged(): void {
            if (input.text !== Inbox.draft)
                input.text = Inbox.draft;
        }

        target: Inbox
    }

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.panelPad
        spacing: Tokens.spaceMd

        PanelHeader {
            title: "Inbox"
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            Repeater {
                model: Inbox.modes

                PickChip {
                    required property int index
                    required property var modelData

                    text: modelData.label
                    selected: Inbox.mode === index
                    onClicked: {
                        Inbox.mode = index;
                        input.forceActiveFocus();
                    }
                }
            }
        }

        ShortcutSheet {
            visible: root.showHelp
            shortcuts: root.shortcuts
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: !root.showHelp
            spacing: Tokens.spaceMd

            // Where it will be written: the folder quiet, the file clear, the #tags beside it
            RowLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    text: " " + Icons.folder + "  "
                    color: Tokens.dim
                    font.family: Tokens.iconFont
                    font.pixelSize: Tokens.fsMeta
                }
                Label {
                    visible: Inbox.destDir !== ""
                    text: Inbox.destDir
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
                Label {
                    Layout.fillWidth: true
                    text: Inbox.destName
                    elide: Text.ElideMiddle
                    font.pixelSize: Tokens.fsMeta
                    font.weight: Font.DemiBold
                }
                Label {
                    visible: Inbox.tags.length > 0
                    text: Inbox.tags.map(t => "#" + t).join(" ")
                    color: Tokens.accent
                    font.pixelSize: Tokens.fsMeta
                }
            }

            // The text box: grows with the text up to a limit, then scrolls
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: root.boxH
                radius: Tokens.rowR + 2
                color: input.activeFocus ? Qt.tint(Tokens.field, Tokens.hoverFill) : Tokens.field
                border.width: 1
                border.color: input.activeFocus ? Qt.alpha(Tokens.accent, 0.5) : Tokens.outline

                Flickable {
                    id: scroller

                    anchors.fill: parent
                    anchors.margins: 14
                    clip: true
                    contentWidth: width
                    contentHeight: input.contentHeight
                    boundsBehavior: Flickable.StopAtBounds

                    TextEdit {
                        id: input

                        width: scroller.width
                        color: Tokens.text
                        selectionColor: Qt.alpha(Tokens.accent, 0.4)
                        selectedTextColor: Tokens.text
                        font.family: Tokens.fontFamily
                        font.pixelSize: Tokens.fsBody
                        wrapMode: TextEdit.Wrap
                        cursorVisible: activeFocus
                        onTextChanged: Inbox.draft = text
                        onCursorRectangleChanged: {
                            if (cursorRectangle.y < scroller.contentY)
                                scroller.contentY = cursorRectangle.y;
                            else if (cursorRectangle.y + cursorRectangle.height > scroller.contentY + scroller.height)
                                scroller.contentY = cursorRectangle.y + cursorRectangle.height - scroller.height;
                        }
                        Keys.onPressed: event => {
                            const k = event.key;
                            const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
                            const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
                            if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                                if (shift)
                                    return;
                                root.save(ctrl);
                            } else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) {
                                Inbox.cycleMode(k === Qt.Key_Backtab || shift ? -1 : 1);
                            } else if (ctrl && k >= Qt.Key_1 && k < Qt.Key_1 + Inbox.modes.length) {
                                Inbox.mode = k - Qt.Key_1;
                            } else if (ctrl && k === Qt.Key_N) {
                                Inbox.moveRecent(1);
                            } else if (ctrl && k === Qt.Key_P) {
                                Inbox.moveRecent(-1);
                            } else if (ctrl && k === Qt.Key_O) {
                                if (Inbox.openRecent(Inbox.recentIndex))
                                    root.closeRequested();
                            } else {
                                return;
                            }
                            event.accepted = true;
                        }
                    }
                }

                Label {
                    x: 14
                    y: 14
                    visible: input.text.length === 0
                    text: Inbox.current.placeholder
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsBody
                }
                TapHandler {
                    onTapped: input.forceActiveFocus()
                }
            }

            // The most recent notes, newest first: a click opens one, ctrl+n / ctrl+p pick one
            Flow {
                Layout.fillWidth: true
                visible: Inbox.recents.length > 0
                spacing: Tokens.spaceSm

                Repeater {
                    model: Inbox.recents

                    Rectangle {
                        id: row

                        required property int index
                        required property var modelData
                        readonly property bool sel: Inbox.recentIndex === index

                        implicitHeight: Tokens.buttonCompact
                        implicitWidth: Math.min(rowContent.implicitWidth + 20, col.width)
                        radius: height / 2
                        color: sel ? Qt.alpha(Tokens.accent, Tokens.selectedAlpha) : (rowHover.hovered ? Tokens.hoverFill : Tokens.well)
                        border.width: 1
                        border.color: sel ? Qt.alpha(Tokens.accent, 0.6) : Tokens.outline

                        Row {
                            id: rowContent

                            anchors.centerIn: parent
                            spacing: Tokens.spaceSm

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Icons.file
                                color: row.sel ? Tokens.accent : Tokens.dim
                                font.family: Tokens.iconFont
                                font.pixelSize: Tokens.fsMeta
                            }
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, 180)
                                text: row.modelData.name.replace(/\.md$/, "")
                                elide: Text.ElideRight
                                font.pixelSize: Tokens.fsMeta
                            }
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Inbox.agoText(row.modelData.t)
                                color: Tokens.dim
                                font.pixelSize: Tokens.fsChip
                            }
                        }
                        HoverHandler {
                            id: rowHover

                            cursorShape: Qt.PointingHandCursor
                        }
                        TapHandler {
                            onTapped: {
                                Inbox.openRecent(row.index);
                                root.closeRequested();
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spaceMd

                Item {
                    Layout.fillWidth: true
                }
                TextButton {
                    enabled: Inbox.canSave
                    text: "Save and open"
                    onClicked: root.save(true)
                }
                TextButton {
                    enabled: Inbox.canSave
                    primary: true
                    text: "Save"
                    onClicked: root.save(false)
                }
            }
        }
    }
}

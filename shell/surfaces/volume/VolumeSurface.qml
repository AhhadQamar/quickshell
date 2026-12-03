// The volume tab: the output in use and the volume on one line, the volume as a ruler,
// the output to play through, the applications playing, and the backlight. A section
// only shows when there is something to choose (one output is just named at the top).
// Built like the other tabs (Wi-Fi, Bluetooth): a PanelHeader, the current item as a
// title, then a SelectList whose single highlight glides between rows.
//
// Shortcuts are not printed on the tab; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int maxRows: 5
    readonly property int rowH: 36
    readonly property var outputs: Audio.outputs
    // Only with more than one output is there anything to choose
    readonly property bool canChoose: outputs.length > 1
    property bool showHelp: false
    // The output the keyboard is on
    property int cursor: 0

    readonly property var shortcuts: [
        Nav.rowLeftRight("Volume down, up"),
        Nav.rowUpDown("Choose an output"),
        {
            "k": ["↵"],
            "d": "Use that output"
        },
        {
            "k": ["M"],
            "d": "Mute"
        },
        {
            "k": ["Wheel"],
            "d": "Volume"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]

    // The drawn picture for an output (the row colours it)
    Component {
        id: speakerPic

        VolumeGlyph {
            level: 0.5
        }
    }
    Component {
        id: headphonesPic

        HeadphonesGlyph {}
    }
    Component {
        id: displayPic

        DisplayGlyph {}
    }

    // A section's name with a thin line running on from it
    component SectionTitle: RowLayout {
        id: section

        property string text: ""

        Layout.fillWidth: true
        spacing: Tokens.spaceMd

        Caption {
            text: section.text
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            height: 1
            color: Tokens.trackThin
        }
    }

    // One application's volume: its name and a slider. Inline, because Quickshell does
    // not resolve a sibling file in a nested folder such as surfaces/volume/.
    component AppVolumeRow: RowLayout {
        id: appRow

        required property var node

        spacing: 10

        Label {
            Layout.preferredWidth: 84
            text: Audio.appName(appRow.node)
            elide: Text.ElideRight
            color: Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }
        Slider {
            Layout.fillWidth: true
            value: appRow.node.audio ? appRow.node.audio.volume : 0
            onMoved: v => Audio.setStream(appRow.node, v)
        }
    }

    function pictureOf(node): Component {
        const kind = Audio.kindOf(node);
        return kind === "headphones" ? headphonesPic : (kind === "display" ? displayPic : speakerPic);
    }

    function move(step: int): void {
        if (!canChoose)
            return;
        cursor = (cursor + step + outputs.length) % outputs.length;
    }

    // The keyboard starts on the output in use
    onOutputsChanged: cursor = Math.max(0, Math.min(outputs.indexOf(Audio.sink), outputs.length - 1))
    Component.onCompleted: cursor = Math.max(0, outputs.indexOf(Audio.sink))

    title: "Volume"
    kind: "tab"
    modal: true
    preferredWidth: 320
    preferredHeight: col.implicitHeight + 28

    Keys.onPressed: event => {
        const intent = Nav.read(event, false);
        if (intent === "help") {
            root.showHelp = !root.showHelp;
        } else if (root.showHelp) {
            return;
        } else if (intent === "left") {
            Audio.nudge(-1);
        } else if (intent === "right") {
            Audio.nudge(1);
        } else if (intent === "down" || intent === "next") {
            move(1);
        } else if (intent === "up" || intent === "prev") {
            move(-1);
        } else if (intent === "accept") {
            if (canChoose && cursor >= 0 && cursor < outputs.length)
                Audio.pick(outputs[cursor]);
        } else if (Nav.plain(event) && event.key === Qt.Key_M) {
            Audio.toggleMute();
        } else {
            return;
        }
        event.accepted = true;
    }

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Tokens.spaceXl
        anchors.rightMargin: Tokens.spaceXl
        anchors.topMargin: Tokens.spaceLg + 2
        spacing: Tokens.spaceMd

        PanelHeader {
            title: "Volume"
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            // Mute: lit while the sound is on
            Chip {
                size: 26
                active: !Audio.muted
                dimmed: Audio.muted
                onClicked: Audio.toggleMute()

                glyph: Component {
                    VolumeGlyph {
                        level: Audio.volume
                        muted: Audio.muted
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

            // The output in use and the volume, on one line
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spaceLg

                Label {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: Audio.sink ? Audio.parts(Audio.sink).title : "No audio output"
                    color: Audio.sink ? Tokens.text : Tokens.dim
                    font.pixelSize: Tokens.fsTitle
                    font.weight: Font.DemiBold
                }
                Label {
                    text: Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%"
                    color: Audio.muted ? Tokens.dim : Tokens.accent
                    font.pixelSize: Tokens.fsTitle
                    font.weight: Font.DemiBold
                }
            }

            Slider {
                Layout.fillWidth: true
                value: Audio.volume
                enabled: !Audio.muted
                onMoved: v => Audio.set(v)
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.canChoose
                spacing: Tokens.spaceSm

                SectionTitle {
                    text: "Output"
                }
                SelectList {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(root.outputs.length, root.maxRows) * (root.rowH + 2)
                    rowHeight: root.rowH
                    model: root.outputs
                    cursor: root.cursor
                    reveal: root.reveal
                    onHoverIndex: index => root.cursor = index

                    delegate: PanelRow {
                        id: row

                        required property var modelData
                        readonly property bool inUse: modelData === Audio.sink

                        onClicked: Audio.pick(modelData)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Tokens.spaceLg
                            anchors.rightMargin: Tokens.spaceLg
                            spacing: Tokens.spaceMd

                            GlyphSlot {
                                glyph: root.pictureOf(row.modelData)
                                tone: row.inUse ? Tokens.accent : Tokens.dim
                            }
                            Label {
                                Layout.fillWidth: true
                                text: Audio.parts(row.modelData).title
                                elide: Text.ElideRight
                                color: row.inUse ? Tokens.accent : Tokens.text
                            }
                            Label {
                                visible: Audio.parts(row.modelData).detail !== ""
                                Layout.maximumWidth: 96
                                text: Audio.parts(row.modelData).detail
                                elide: Text.ElideRight
                                color: Tokens.dim
                                font.pixelSize: Tokens.fsChip
                            }
                            CheckGlyph {
                                Layout.preferredWidth: 14
                                Layout.preferredHeight: 14
                                visible: row.inUse
                                color: Tokens.accent
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: Audio.streams.length > 0
                spacing: Tokens.spaceSm

                SectionTitle {
                    text: "Applications"
                }
                Repeater {
                    model: Audio.streams.slice(0, 3)

                    AppVolumeRow {
                        required property var modelData

                        Layout.fillWidth: true
                        node: modelData
                    }
                }
                Label {
                    visible: Audio.streams.length > 3
                    text: "+" + (Audio.streams.length - 3) + " more"
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsChip
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: Brightness.available
                spacing: Tokens.spaceSm

                SectionTitle {
                    text: "Brightness"
                }
                Slider {
                    Layout.fillWidth: true
                    from: 1
                    to: 100
                    value: Brightness.percent
                    onMoved: v => Brightness.set(v)
                }
            }
        }
    }

    WheelHandler {
        onWheel: event => Audio.nudge(event.angleDelta.y)
    }
}

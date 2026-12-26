// The volume tab: the output in use and the volume on one line, the volume as a ruler,
// the output to play through, the applications playing, and the backlight. A section
// only shows when there is something to choose (one output is just named at the top).
// Built like the other tabs (Wi-Fi, Bluetooth): a PanelHeader, then cards: the volume, the
// outputs, the applications, and the microphone and backlight.
//
// Shortcuts are not printed on the tab; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int maxRows: 4
    readonly property int rowH: 34
    readonly property var outputs: Audio.outputs
    // Only with more than one output is there anything to choose
    readonly property bool canChoose: outputs.length > 1
    property bool showHelp: false
    // The output the keyboard is on, remembered as itself: the list is rebuilt
    // whenever any audio node comes or goes
    property var chosen: null
    readonly property int cursor: {
        const i = outputs.indexOf(chosen);
        return i >= 0 ? i : Math.max(0, outputs.indexOf(Audio.sink));
    }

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
            "k": ["I"],
            "d": "Mute the microphone"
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

    // A level at the right end of its line
    component Percent: Label {
        property real value: 0

        Layout.preferredWidth: 34
        horizontalAlignment: Text.AlignRight
        text: Math.round(value) + "%"
        color: Tokens.dim
        font.pixelSize: Tokens.fsMeta
        font.weight: Font.DemiBold
    }

    // One application's volume: its name (click to mute it) and a slider. Inline,
    // because Quickshell does not resolve a sibling file in surfaces/volume/.
    component AppVolumeRow: ColumnLayout {
        id: appRow

        required property var node
        readonly property bool muted: node.audio?.muted ?? false

        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceMd

            // The whole line is the name's: click it to mute
            TextLink {
                maxWidth: appRow.width - 90
                text: Audio.streamName(appRow.node)
                plain: !appRow.muted
                onClicked: Audio.toggleStream(appRow.node)
            }
            Item {
                Layout.fillWidth: true
            }
            Percent {
                Layout.preferredWidth: 44
                text: appRow.muted ? "Muted" : Math.round(value) + "%"
                value: (appRow.node.audio?.volume ?? 0) * 100
            }
        }
        Slider {
            Layout.fillWidth: true
            compact: true
            tint: Tokens.dim
            opacity: appRow.muted ? 0.45 : 1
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
        chosen = outputs[(cursor + step + outputs.length) % outputs.length];
    }

    title: "Volume"
    kind: "tab"
    modal: true
    preferredWidth: 340
    preferredHeight: col.implicitHeight + 36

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
        } else if (Nav.plain(event) && event.key === Qt.Key_I) {
            Audio.toggleMic();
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
        anchors.topMargin: Tokens.spaceXl
        spacing: Tokens.spaceLg

        PanelHeader {
            title: "Volume"
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp
        }

        ShortcutSheet {
            visible: root.showHelp
            shortcuts: root.shortcuts
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: !root.showHelp
            spacing: Tokens.spaceLg

            // The volume: click the speaker to mute
            Card {
                reveal: root.reveal
                gap: Tokens.spaceLg

                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: Tokens.spaceSm
                    Layout.bottomMargin: 0
                    spacing: Tokens.spaceLg

                    Chip {
                        size: 36
                        active: !Audio.muted
                        underline: false
                        onClicked: Audio.toggleMute()
                        glyph: Component {
                            VolumeGlyph {
                                level: Audio.volume
                                muted: Audio.muted
                            }
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: Audio.sink ? Audio.parts(Audio.sink).title : "No audio output"
                        color: Audio.sink ? Tokens.text : Tokens.dim
                    }
                    Label {
                        text: Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%"
                        color: Audio.muted ? Tokens.dim : Tokens.text
                        font.pixelSize: Tokens.fsHero
                        font.weight: Font.DemiBold
                    }
                }
                Slider {
                    Layout.fillWidth: true
                    Layout.leftMargin: Tokens.spaceSm
                    Layout.rightMargin: Tokens.spaceSm
                    compact: true
                    value: Audio.volume
                    enabled: !Audio.muted
                    onMoved: v => Audio.set(v)
                }
            }

            Card {
                visible: root.canChoose
                reveal: root.reveal
                at: 1
                gap: Tokens.spaceSm

                SectionTitle {
                    text: "Output"
                }
                SelectList {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(root.outputs.length, root.maxRows) * (root.rowH + 2)
                    rowHeight: root.rowH
                    model: ScriptModel {
                        values: root.outputs
                    }
                    glideFill: Tokens.hoverFill
                    glideBorder: "transparent"
                    cursor: root.cursor
                    reveal: root.reveal
                    onHoverIndex: index => root.chosen = root.outputs[index]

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
                                color: row.inUse ? Tokens.accent : Tokens.dim
                                font.pixelSize: Tokens.fsMeta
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

            Card {
                visible: Audio.streams.length > 0
                reveal: root.reveal
                at: 2
                gap: Tokens.spaceSm

                SectionTitle {
                    text: "Applications"
                }
                // All of them, scrolling past four
                Flickable {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(apps.implicitHeight, 3 * 42 + 2 * Tokens.spaceMd)
                    contentHeight: apps.implicitHeight
                    interactive: contentHeight > height
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    ColumnLayout {
                        id: apps

                        width: parent.width
                        spacing: Tokens.spaceMd

                        Repeater {
                            // Keeps the other rows (and a drag) when a stream comes or goes
                            model: ScriptModel {
                                values: Audio.streams
                            }

                            AppVolumeRow {
                                required property var modelData

                                Layout.fillWidth: true
                                node: modelData
                            }
                        }
                    }
                }
            }

            // Microphone and backlight
            Card {
                visible: !!Audio.source?.audio || Brightness.available
                reveal: root.reveal
                at: 3
                gap: Tokens.spaceMd

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Tokens.spaceSm
                    Layout.rightMargin: Tokens.spaceSm
                    visible: !!Audio.source?.audio
                    spacing: Tokens.spaceXs

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spaceMd

                        Chip {
                            size: 24
                            active: !Audio.micMuted
                            underline: false
                            icon: Audio.micMuted ? Icons.micOff : Icons.mic
                            onClicked: Audio.toggleMic()
                        }
                        Label {
                            Layout.fillWidth: true
                            text: "Microphone"
                            font.pixelSize: Tokens.fsMeta
                        }
                        Percent {
                            value: Audio.micVolume * 100
                        }
                    }
                    Slider {
                        Layout.fillWidth: true
                        compact: true
                        tint: Tokens.dim
                        opacity: Audio.micMuted ? 0.45 : 1
                        value: Audio.micVolume
                        onMoved: v => Audio.setMic(v)
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Tokens.spaceSm
                    Layout.rightMargin: Tokens.spaceSm
                    visible: Brightness.available
                    spacing: Tokens.spaceXs

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spaceMd

                        Chip {
                            size: 24
                            glyph: Component {
                                BrightnessGlyph {
                                    level: Brightness.percent / 100
                                }
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            text: "Brightness"
                            font.pixelSize: Tokens.fsMeta
                        }
                        Percent {
                            value: Brightness.percent
                        }
                    }
                    Slider {
                        Layout.fillWidth: true
                        compact: true
                        tint: Tokens.dim
                        from: 1
                        to: 100
                        value: Brightness.percent
                        onMoved: v => Brightness.set(v)
                    }
                }
                Pill {
                    Layout.alignment: Qt.AlignRight
                    visible: Audio.inputs.length > 1
                    text: "Switch mic"
                    onClicked: Audio.nextInput()
                }
            }
        }
    }

    WheelHandler {
        onWheel: event => Audio.nudge(event.angleDelta.y)
    }
}

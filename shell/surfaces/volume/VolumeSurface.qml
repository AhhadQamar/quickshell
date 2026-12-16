// The volume tab: the output in use and the volume on one line, the volume as a ruler,
// the output to play through, the applications playing, and the backlight. A section
// only shows when there is something to choose (one output is just named at the top).
// Built like the other tabs (Wi-Fi, Bluetooth): a PanelHeader, the current item as a
// title, then a SelectList whose single highlight glides between rows.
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

    readonly property int maxRows: 5
    readonly property int rowH: 36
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

    // A section's name, a thin line running on from it, then its value and actions
    component SectionTitle: RowLayout {
        id: section

        property string text: ""
        default property alias trailing: extra.data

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
        RowLayout {
            id: extra

            spacing: Tokens.spaceXl
        }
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
    component AppVolumeRow: RowLayout {
        id: appRow

        required property var node
        readonly property bool muted: node.audio?.muted ?? false

        spacing: 10

        TextAction {
            Layout.preferredWidth: 84
            maxWidth: 84
            text: Audio.streamName(appRow.node)
            opacity: appRow.muted ? 0.45 : 1
            onClicked: Audio.toggleStream(appRow.node)
        }
        Slider {
            Layout.fillWidth: true
            opacity: appRow.muted ? 0.45 : 1
            value: appRow.node.audio ? appRow.node.audio.volume : 0
            onMoved: v => Audio.setStream(appRow.node, v)
        }
        Percent {
            value: (appRow.node.audio?.volume ?? 0) * 100
            opacity: appRow.muted ? 0.45 : 1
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
            spacing: Tokens.spaceXl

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
                // All of them, scrolling past four
                Flickable {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(apps.implicitHeight, 4 * 24 + 3 * Tokens.spaceSm)
                    contentHeight: apps.implicitHeight
                    interactive: contentHeight > height
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    ColumnLayout {
                        id: apps

                        width: parent.width
                        spacing: Tokens.spaceSm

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

            ColumnLayout {
                Layout.fillWidth: true
                visible: !!Audio.source?.audio
                spacing: Tokens.spaceSm

                SectionTitle {
                    text: "Microphone"

                    TextAction {
                        visible: Audio.inputs.length > 1
                        text: "Switch"
                        onClicked: Audio.nextInput()
                    }
                    TextAction {
                        text: Audio.micMuted ? "Unmute" : "Mute"
                        lead: Audio.micMuted
                        onClicked: Audio.toggleMic()
                    }
                    Percent {
                        value: Audio.micVolume * 100
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: Audio.source ? Audio.parts(Audio.source).title : ""
                    elide: Text.ElideRight
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
                Slider {
                    Layout.fillWidth: true
                    opacity: Audio.micMuted ? 0.45 : 1
                    value: Audio.micVolume
                    onMoved: v => Audio.setMic(v)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: Brightness.available
                spacing: Tokens.spaceSm

                SectionTitle {
                    text: "Brightness"

                    Percent {
                        value: Brightness.percent
                    }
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

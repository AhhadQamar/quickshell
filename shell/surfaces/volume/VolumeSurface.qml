// The sound tab, one job at a time: Output, Input and Apps. Output and Input each have one
// large control and, when there is more than one, the devices to choose from. Apps lists
// what is playing, each with its own ruler.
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

    readonly property var tabs: ["Output", "Input", "Apps"]
    property int tab: 0
    property bool showHelp: false
    readonly property int rowH: 38
    // Output and Input: the devices of the tab, and the one in use
    readonly property var devices: tab === 1 ? Audio.inputs : (tab === 0 ? Audio.outputs : [])
    readonly property var current: tab === 1 ? Audio.source : Audio.sink
    // The row the keyboard is on, remembered as itself: the lists are rebuilt whenever any
    // audio node comes or goes
    property var chosen: null
    readonly property var rows: tab === 2 ? Audio.streams : devices
    readonly property int cursor: {
        const i = rows.indexOf(chosen);
        return i >= 0 ? i : Math.max(0, rows.indexOf(current));
    }

    readonly property var shortcuts: [
        {
            "k": ["Tab"],
            "d": "Output, input, apps"
        },
        Nav.rowLeftRight("Turn down, up"),
        Nav.rowUpDown("Choose a device or app"),
        {
            "k": ["↵"],
            "d": "Use that device, or mute that app"
        },
        {
            "k": ["M"],
            "d": "Mute the output"
        },
        {
            "k": ["I"],
            "d": "Mute the microphone"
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

    function pictureOf(node): Component {
        const kind = Audio.kindOf(node);
        return kind === "headphones" ? headphonesPic : (kind === "display" ? displayPic : speakerPic);
    }

    function move(step: int): void {
        if (rows.length > 0)
            chosen = rows[(cursor + step + rows.length) % rows.length];
    }

    // Left, right and the wheel act on what the tab is about
    function turn(step: int): void {
        if (tab === 0) {
            Audio.nudge(step);
        } else if (tab === 1) {
            Audio.setMic(Audio.micVolume + step * 0.05);
        } else {
            const node = rows[cursor];
            if (node?.audio)
                Audio.setStream(node, node.audio.volume + step * 0.05);
        }
    }

    function accept(): void {
        const node = rows[cursor];
        if (!node)
            return;
        if (tab === 0)
            Audio.pick(node);
        else if (tab === 1)
            Audio.pickInput(node);
        else
            Audio.toggleStream(node);
    }

    function show(index: int): void {
        tab = (index + tabs.length) % tabs.length;
        chosen = null;
    }

    title: "Volume"
    kind: "tab"
    modal: true
    preferredWidth: 360
    preferredHeight: col.implicitHeight + 40

    Keys.onPressed: event => {
        const intent = Nav.read(event, false);
        if (intent === "help") {
            root.showHelp = !root.showHelp;
        } else if (root.showHelp) {
            return;
        } else if (intent === "next") {
            show(tab + 1);
        } else if (intent === "prev") {
            show(tab - 1);
        } else if (intent === "left") {
            turn(-1);
        } else if (intent === "right") {
            turn(1);
        } else if (intent === "down") {
            move(1);
        } else if (intent === "up") {
            move(-1);
        } else if (intent === "accept") {
            accept();
        } else if (Nav.plain(event) && event.key === Qt.Key_M) {
            Audio.toggleMute();
        } else if (Nav.plain(event) && event.key === Qt.Key_I) {
            Audio.toggleMic();
        } else {
            return;
        }
        event.accepted = true;
    }

    // One application: its name (click to mute it), its level and its ruler
    component AppVolumeRow: Rectangle {
        id: appRow

        required property var node
        property bool cursor: false
        readonly property bool muted: node.audio?.muted ?? false

        implicitHeight: lines.implicitHeight + 2 * Tokens.spaceMd
        radius: Tokens.rowR
        color: cursor ? Tokens.hoverFill : "transparent"

        ColumnLayout {
            id: lines

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Tokens.spaceMd
            anchors.rightMargin: Tokens.spaceMd
            spacing: Tokens.spaceSm

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spaceLg

                Chip {
                    size: 26
                    active: !appRow.muted
                    underline: false
                    onClicked: Audio.toggleStream(appRow.node)
                    glyph: Component {
                        VolumeGlyph {
                            level: appRow.node.audio?.volume ?? 0
                            muted: appRow.muted
                        }
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: Audio.streamName(appRow.node)
                    elide: Text.ElideRight
                    color: appRow.muted ? Tokens.dim : Tokens.text
                }
                Caption {
                    text: appRow.muted ? "Muted" : Math.round((appRow.node.audio?.volume ?? 0) * 100) + "%"
                }
            }
            Slider {
                Layout.fillWidth: true
                bold: true
                compact: true
                opacity: appRow.muted ? 0.45 : 1
                value: appRow.node.audio ? appRow.node.audio.volume : 0
                onMoved: v => Audio.setStream(appRow.node, v)
            }
        }
    }

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Tokens.spaceXl
        anchors.rightMargin: Tokens.spaceXl
        anchors.topMargin: Tokens.spaceXl
        spacing: Tokens.spaceXl

        PanelHeader {
            title: "Volume"
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp
        }

        GlassTabs {
            Layout.alignment: Qt.AlignHCenter
            visible: !root.showHelp
            labels: root.tabs.map((name, i) => i === 2 && Audio.streams.length > 0 ? name + "  " + Audio.streams.length : name)
            selected: root.tab
            onPicked: i => root.show(i)
        }

        ShortcutSheet {
            visible: root.showHelp
            shortcuts: root.shortcuts
        }

        Card {
            visible: !root.showHelp && root.tab === 0
            reveal: root.reveal

            SoundHero {
                Layout.fillWidth: true
                Layout.margins: Tokens.spaceMd
                name: Audio.sink ? Audio.parts(Audio.sink).title : "No audio output"
                level: Audio.volume
                muted: Audio.muted
                glyph: Component {
                    VolumeGlyph {
                        level: Audio.volume
                        muted: Audio.muted
                    }
                }
                onMutePressed: Audio.toggleMute()
                onMoved: v => Audio.set(v)
            }
        }
        Card {
            visible: !root.showHelp && root.tab === 1
            reveal: root.reveal

            SoundHero {
                Layout.fillWidth: true
                Layout.margins: Tokens.spaceMd
                name: Audio.source ? Audio.parts(Audio.source).title : "No microphone"
                level: Audio.micVolume
                muted: Audio.micMuted
                icon: Audio.micMuted ? Icons.micOff : Icons.mic
                onMutePressed: Audio.toggleMic()
                onMoved: v => Audio.setMic(v)
            }
        }

        // The devices, when there is a choice
        Card {
            visible: !root.showHelp && root.devices.length > 1
            reveal: root.reveal
            at: 1

            SelectList {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(root.devices.length, 4) * (root.rowH + 2)
                rowHeight: root.rowH
                model: ScriptModel {
                    values: root.devices
                }
                highlight: WashHighlight {}
                cursor: root.cursor
                reveal: root.reveal
                onHoverIndex: index => root.chosen = root.devices[index]

                delegate: PanelRow {
                    id: row

                    required property var modelData
                    readonly property bool inUse: modelData === root.current

                    onClicked: root.tab === 1 ? Audio.pickInput(modelData) : Audio.pick(modelData)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Tokens.spaceLg
                        anchors.rightMargin: Tokens.spaceLg
                        spacing: Tokens.spaceLg

                        GlyphSlot {
                            visible: root.tab === 0
                            glyph: root.pictureOf(row.modelData)
                            tone: row.inUse ? Tokens.accent : Tokens.dim
                        }
                        Label {
                            Layout.fillWidth: true
                            text: Audio.parts(row.modelData).title
                            elide: Text.ElideRight
                            color: row.inUse ? Tokens.text : Tokens.dim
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

        // Apps: all of them, scrolling past four
        Card {
            visible: !root.showHelp && root.tab === 2
            reveal: root.reveal
            at: 1

            Caption {
                Layout.alignment: Qt.AlignHCenter
                Layout.margins: Tokens.spaceXl
                visible: Audio.streams.length === 0
                text: "Nothing is playing"
            }
            Flickable {
                Layout.fillWidth: true
                visible: Audio.streams.length > 0
                Layout.preferredHeight: Math.min(apps.implicitHeight, 4 * 68)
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
                            required property int index

                            Layout.fillWidth: true
                            node: modelData
                            cursor: index === root.cursor
                        }
                    }
                }
            }
        }
    }

    WheelHandler {
        onWheel: event => root.turn(event.angleDelta.y > 0 ? 1 : -1)
    }
}

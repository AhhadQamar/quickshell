// The sound tab, built like the Wi-Fi and Bluetooth tabs: a header with the on/off switch,
// the output in use on a card of its own, then cards for the outputs, the microphone and the
// apps that are playing.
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

    property bool showHelp: false
    readonly property bool hasMic: !!Audio.source?.audio
    // Everything the keyboard can be on, top to bottom: { at, node }
    readonly property var lines: {
        const entry = (at, node) => ({
                    "at": at,
                    "node": node
                });
        let all = [entry("out", null)];
        if (Audio.outputs.length > 1)
            all = all.concat(Audio.outputs.map(n => entry("outputs", n)));
        if (hasMic)
            all.push(entry("mic", null));
        if (hasMic && Audio.inputs.length > 1)
            all = all.concat(Audio.inputs.map(n => entry("inputs", n)));
        return all.concat(Audio.streams.map(n => entry("apps", n)));
    }
    property int cursor: 0
    readonly property var line: lines[Math.max(0, Math.min(cursor, lines.length - 1))]
    // The row of a list the keyboard is on, or -1 while it is elsewhere
    function rowIn(at: string, nodes): int {
        return line.at === at ? nodes.indexOf(line.node) : -1;
    }

    readonly property var shortcuts: [
        Nav.rowUpDown("Move"),
        Nav.rowLeftRight("Turn down, up"),
        {
            "k": ["↵"],
            "d": "Use that device, or mute"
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

    function move(step: int): void {
        cursor = (cursor + step + lines.length) % lines.length;
    }

    function hover(at: string, node): void {
        const i = lines.findIndex(l => l.at === at && l.node === node);
        if (i >= 0)
            cursor = i;
    }

    // Left, right and the wheel change the level of whatever section the keyboard is in
    function turn(step: int): void {
        if (line.at === "apps") {
            if (line.node.audio)
                Audio.setStream(line.node, line.node.audio.volume + step * 0.05);
        } else if (line.at === "mic" || line.at === "inputs") {
            Audio.setMic(Audio.micVolume + step * 0.05);
        } else {
            Audio.nudge(step);
        }
    }

    function accept(): void {
        if (line.at === "out")
            Audio.toggleMute();
        else if (line.at === "outputs")
            Audio.pick(line.node);
        else if (line.at === "mic")
            Audio.toggleMic();
        else if (line.at === "inputs")
            Audio.pickInput(line.node);
        else
            Audio.toggleStream(line.node);
    }

    function kindName(node): string {
        const kind = Audio.kindOf(node);
        return kind === "headphones" ? "Headphones" : (kind === "display" ? "Display" : "Speakers");
    }

    function pictureOf(node): Component {
        const kind = Audio.kindOf(node);
        return kind === "headphones" ? headphonesPic : (kind === "display" ? displayPic : speakerPic);
    }

    // Keep the keyboard's section in view when the panel is taller than it may be
    function follow(): void {
        const card = line.at === "apps" ? appsCard : (line.at === "mic" || line.at === "inputs" ? micCard : (line.at === "outputs" ? outputsCard : heroCard));
        const top = card.mapToItem(col, 0, 0).y;
        const bottom = top + card.height;
        if (top < view.contentY)
            view.contentY = line.at === "out" ? 0 : top;
        else if (bottom > view.contentY + view.height)
            view.contentY = bottom - view.height;
    }

    title: "Volume"
    kind: "tab"
    modal: true
    preferredWidth: 380
    preferredHeight: Math.min(Tokens.maxStageH - 80, col.implicitHeight + 36)

    onCursorChanged: follow()

    Keys.onPressed: event => {
        const intent = Nav.read(event, false);
        if (intent === "help")
            root.showHelp = !root.showHelp;
        else if (root.showHelp)
            return;
        else if (intent === "up" || intent === "prev")
            move(-1);
        else if (intent === "down" || intent === "next")
            move(1);
        else if (intent === "left")
            turn(-1);
        else if (intent === "right")
            turn(1);
        else if (intent === "accept")
            accept();
        else if (Nav.plain(event) && event.key === Qt.Key_M)
            Audio.toggleMute();
        else if (Nav.plain(event) && event.key === Qt.Key_I)
            Audio.toggleMic();
        else
            return;
        event.accepted = true;
    }

    Component {
        id: speakerPic

        VolumeGlyph {
            level: 0.6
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

    Flickable {
        id: view

        anchors.fill: parent
        anchors.leftMargin: Tokens.spaceXl
        anchors.rightMargin: Tokens.spaceXl
        anchors.topMargin: Tokens.spaceXl
        anchors.bottomMargin: Tokens.spaceLg
        contentHeight: col.implicitHeight
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ColumnLayout {
            id: col

            width: parent.width
            spacing: Tokens.spaceLg

            PanelHeader {
                title: "Volume"
                status: Audio.muted ? "Muted" : ""
                helpOn: root.showHelp
                onHelpToggled: root.showHelp = !root.showHelp

                // Lit while the sound is on
                Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    on: !Audio.muted
                    onClicked: Audio.toggleMute()
                }
            }

            ShortcutSheet {
                visible: root.showHelp
                shortcuts: root.shortcuts
            }

            // The output in use and its volume
            Card {
                id: heroCard

                visible: !root.showHelp
                reveal: root.reveal
                lit: true
                gap: Tokens.spaceXl

                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: Tokens.spaceSm
                    Layout.bottomMargin: 0
                    spacing: Tokens.spaceXl

                    IconPlate {
                        plate: 44
                        round: true
                        glowReach: 6
                        glyph: Audio.sink ? root.pictureOf(Audio.sink) : speakerPic
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spaceXs

                        Label {
                            Layout.fillWidth: true
                            text: Audio.sink ? Audio.parts(Audio.sink).title : "No audio output"
                            elide: Text.ElideRight
                            font.pixelSize: Tokens.fsTitle
                            font.weight: Font.DemiBold
                        }
                        Caption {
                            text: Audio.sink ? root.kindName(Audio.sink) : ""
                        }
                    }
                    Label {
                        text: Math.round(Audio.volume * 100) + "%"
                        color: Audio.muted ? Tokens.dim : Tokens.accent
                        font.pixelSize: Tokens.fsHero
                        font.weight: Font.DemiBold
                        font.features: {
                            "tnum": 1
                        }
                    }
                }
                // What is playing, live
                LiveRuler {
                    Layout.fillWidth: true
                    Layout.leftMargin: Tokens.spaceSm
                    Layout.rightMargin: Tokens.spaceSm
                    node: Audio.sink
                    muted: Audio.muted
                }
                LevelBar {
                    Layout.fillWidth: true
                    Layout.margins: Tokens.spaceSm
                    Layout.topMargin: 0
                    level: Audio.volume
                    muted: Audio.muted
                    onMoved: v => Audio.set(v)
                }
            }

            Card {
                id: outputsCard

                visible: !root.showHelp && Audio.outputs.length > 1
                reveal: root.reveal
                at: 1
                gap: Tokens.spaceMd

                SectionTitle {
                    text: "Outputs"
                }
                DeviceList {
                    devices: Audio.outputs
                    current: Audio.sink
                    reveal: root.reveal
                    cursor: root.rowIn("outputs", Audio.outputs)
                    nameOf: node => Audio.parts(node).title
                    kindOf: node => root.kindName(node)
                    pictureOf: node => root.pictureOf(node)
                    onHoverIndex: index => root.hover("outputs", Audio.outputs[index])
                    onPicked: node => Audio.pick(node)
                }
            }

            Card {
                id: micCard

                visible: !root.showHelp && root.hasMic
                reveal: root.reveal
                at: 2
                gap: Tokens.spaceMd

                SectionTitle {
                    text: "Microphone"

                    Label {
                        text: Audio.micMuted ? "Muted" : Math.round(Audio.micVolume * 100) + "%"
                        color: Tokens.dim
                        font.pixelSize: Tokens.fsMeta
                    }
                    Toggle {
                        on: !Audio.micMuted
                        onClicked: Audio.toggleMic()
                    }
                }
                // What is being heard, live
                LiveRuler {
                    Layout.fillWidth: true
                    Layout.leftMargin: Tokens.spaceSm
                    Layout.rightMargin: Tokens.spaceSm
                    node: Audio.source
                    muted: Audio.micMuted
                }
                LevelBar {
                    Layout.fillWidth: true
                    Layout.margins: Tokens.spaceSm
                    level: Audio.micVolume
                    muted: Audio.micMuted
                    onMoved: v => Audio.setMic(v)
                }
                DeviceList {
                    visible: Audio.inputs.length > 1
                    devices: Audio.inputs
                    current: Audio.source
                    reveal: root.reveal
                    cursor: root.rowIn("inputs", Audio.inputs)
                    nameOf: node => Audio.parts(node).title
                    kindOf: node => "Microphone"
                    onHoverIndex: index => root.hover("inputs", Audio.inputs[index])
                    onPicked: node => Audio.pickInput(node)
                }
            }

            Card {
                id: appsCard

                visible: !root.showHelp && Audio.streams.length > 0
                reveal: root.reveal
                at: 3
                gap: Tokens.spaceXs

                SectionTitle {
                    text: "Apps"
                }
                Repeater {
                    // Keeps the other rows (and a drag) when a stream comes or goes
                    model: ScriptModel {
                        values: Audio.streams
                    }

                    Rectangle {
                        id: app

                        required property var modelData
                        readonly property bool muted: modelData.audio?.muted ?? false

                        Layout.fillWidth: true
                        implicitHeight: body.implicitHeight + 2 * Tokens.spaceMd
                        radius: Tokens.rowR
                        color: root.line.node === modelData ? Tokens.hoverFill : "transparent"

                        HoverHandler {
                            onHoveredChanged: if (hovered)
                                root.hover("apps", app.modelData)
                        }

                        ColumnLayout {
                            id: body

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Tokens.spaceSm
                            anchors.rightMargin: Tokens.spaceSm
                            spacing: Tokens.spaceSm

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Tokens.spaceMd

                                // The app's own icon, when it names one the theme has
                                AppIcon {
                                    visible: source !== ""
                                    size: 18
                                    source: Quickshell.iconPath(app.modelData.properties?.["application.icon-name"] ?? "", true)
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: Audio.streamName(app.modelData)
                                    elide: Text.ElideRight
                                    color: app.muted ? Tokens.dim : Tokens.text
                                }
                                Label {
                                    text: Math.round((app.modelData.audio?.volume ?? 0) * 100) + "%"
                                    color: Tokens.dim
                                    font.pixelSize: Tokens.fsMeta
                                }
                                Toggle {
                                    on: !app.muted
                                    onClicked: Audio.toggleStream(app.modelData)
                                }
                            }
                            LevelBar {
                                Layout.fillWidth: true
                                level: app.modelData.audio?.volume ?? 0
                                muted: app.muted
                                onMoved: v => Audio.setStream(app.modelData, v)
                            }
                        }
                    }
                }
            }
        }
    }

    WheelHandler {
        enabled: !view.interactive
        onWheel: event => root.turn(event.angleDelta.y > 0 ? 1 : -1)
    }
}

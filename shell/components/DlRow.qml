// One download in the list. The list hangs off a spine: a thin vertical line with a node per
// download (a pulsing dot while it downloads, a ring while it waits or is paused, red when it
// failed, a small grey dot when it is done). Beside the node: the name and what it is up to, a
// hairline of progress along the bottom, and on the right either its speed or, under the pointer
// or the cursor, its actions. The row under the cursor lifts into a glass card and swaps the
// hairline for a ruler. A second click (or Enter) opens the details under it. The first row of
// a group also carries the group's caption.
import QtQuick
import qs.core

Item {
    id: row

    required property var modelData
    required property int index

    // Set by the panel
    property bool current: false
    property bool picked: false
    property bool expanded: false
    property string caption: ""
    property int captionN: 0
    property bool first: false
    property bool last: false
    // Driven by the list's add and remove transitions
    property real fade: 1

    opacity: fade

    signal clicked(bool ctrl)
    signal pauseClicked
    signal retryClicked
    signal relinkClicked
    signal openClicked
    signal folderClicked
    signal copyClicked
    signal removeClicked
    signal tipped(string text)

    readonly property var d: modelData
    readonly property string st: d.state
    readonly property string node: d.node
    readonly property bool hovered: hover.hovered
    readonly property bool showActions: hovered || current
    // The row's top part is always topH; the row under the cursor grows below it for the ruler
    readonly property int topH: 52
    readonly property bool ruled: current && d.barOn
    readonly property int baseH: ruled ? 80 : topH
    readonly property int textX: 56
    readonly property int capH: caption !== "" ? 28 : 0
    readonly property real nodeY: capH + topH / 2
    readonly property int detailsH: 10 + d.info.length * 18
    readonly property color tone: node === "failed" ? Tokens.critical : (node === "live" ? Tokens.accent : Tokens.dim)
    property real pulse: 0
    property real flash: 0

    height: capH + baseH + (expanded ? detailsH : 0)

    Behavior on height {
        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    // A state change lights the row's edge once
    onStChanged: {
        if (st === "done" || st === "seeding" || st === "failed")
            flashAnim.restart();
    }

    NumberAnimation {
        id: flashAnim

        target: row
        property: "flash"
        from: 1
        to: 0
        duration: Tokens.sweepMs * 2
        easing.type: Easing.OutCubic
    }

    // ---- The spine: its segment, the group caption, the node ----------------
    Rectangle {
        x: 24
        y: row.first ? row.nodeY : 0
        width: 1
        height: (row.last ? row.nodeY : row.height) - y
        color: Qt.alpha(Tokens.text, 0.12)
    }

    Row {
        visible: row.caption !== ""
        x: row.textX
        y: row.capH - height - 6
        spacing: Tokens.spaceMd

        Label {
            text: row.caption
            color: row.d.group === "failed" ? Tokens.critical : (row.d.group === "active" ? Tokens.text : Tokens.dim)
            font.pixelSize: Tokens.fsChip
        }
        Label {
            text: String(row.captionN)
            color: Tokens.dim
            opacity: 0.7
            font.pixelSize: Tokens.fsChip
        }
    }

    // A ripple that leaves the node of whatever is downloading
    Rectangle {
        visible: row.node === "live"
        x: 24.5 - width / 2
        y: row.nodeY - height / 2
        width: dot.width + 12 * row.pulse
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Tokens.accent, 0.55 * (1 - row.pulse))
    }

    SequentialAnimation on pulse {
        running: row.node === "live" && row.visible && !Tokens.reduceMotion
        loops: Animation.Infinite

        NumberAnimation {
            from: 0
            to: 1
            duration: Tokens.ambientMs * 2.2
            easing.type: Tokens.easeMove
        }
        PauseAnimation {
            duration: Tokens.ambientMs
        }
    }

    Rectangle {
        id: dot

        x: 24.5 - width / 2
        y: row.nodeY - height / 2
        width: row.node === "done" ? 5 : (row.node === "live" && row.current ? 11 : 9)
        height: width
        radius: width / 2
        color: row.node === "live" ? Tokens.accent : (row.node === "failed" ? Tokens.critical : (row.node === "seed" ? Qt.alpha(Tokens.text, 0.7) : (row.node === "done" ? Qt.alpha(Tokens.text, 0.35) : Tokens.surface)))
        border.width: row.node === "paused" || row.node === "wait" ? 1.5 : 0
        border.color: row.node === "paused" ? Qt.alpha(Tokens.text, 0.6) : Qt.alpha(Tokens.text, 0.28)
        opacity: row.d.breathing ? 0.4 + 0.6 * row.pulse : 1

        Behavior on width {
            NumberAnimation {
                duration: Tokens.baseMs
                easing.type: Tokens.easeMove
            }
        }
    }

    // ---- Everything else sits below the caption -----------------------------
    Item {
        id: inner

        y: row.capH
        width: row.width
        height: row.baseH + (row.expanded ? row.detailsH : 0)

        HoverHandler {
            id: hover
        }
        TapHandler {
            acceptedModifiers: Qt.NoModifier
            onTapped: if (!actionsHover.hovered)
                row.clicked(false)
        }
        TapHandler {
            acceptedModifiers: Qt.ControlModifier
            onTapped: if (!actionsHover.hovered)
                row.clicked(true)
        }

        Rectangle {
            x: 42
            width: parent.width - 42
            height: parent.height
            radius: Tokens.rowR + 2
            color: row.picked ? Qt.alpha(Tokens.accent, Tokens.selectedAlpha) : (row.hovered && !row.current ? Tokens.well : "transparent")
            gradient: row.current && !row.picked ? lift : null
            border.width: 1
            border.color: row.flash > 0.01 ? Qt.alpha(row.tone, 0.2 + 0.7 * row.flash) : (row.current ? Qt.alpha(Tokens.text, 0.1) : "transparent")

            Gradient {
                id: lift

                GradientStop {
                    position: 0
                    color: Qt.alpha(Tokens.text, 0.075)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(Tokens.text, 0.025)
                }
            }

            EdgeLight {
                visible: row.current
                corner: Tokens.rowR + 2
            }

            Behavior on color {
                ColorAnimation {
                    duration: Tokens.fadeMs
                }
            }
        }

        // Name and what it is up to
        Item {
            x: row.textX
            width: row.width - row.textX - 176
            height: row.topH

            Label {
                anchors.left: parent.left
                anchors.right: parent.right
                y: 8
                text: row.d.name
                color: row.st === "cancelled" ? Tokens.dim : Tokens.text
                font.pixelSize: Tokens.fsBody
                font.weight: Font.DemiBold
                elide: Text.ElideMiddle
            }
            Label {
                anchors.left: parent.left
                anchors.right: parent.right
                y: 28
                text: row.d.meta
                color: row.st === "failed" ? Tokens.critical : Tokens.dim
                font.pixelSize: Tokens.fsChip
                elide: Text.ElideRight
            }
        }

        // Progress for every row but the one under the cursor: a hairline
        Item {
            visible: row.d.barOn && !row.ruled
            x: row.textX
            y: row.topH - 1
            width: row.width - row.textX - 16
            height: 1

            Rectangle {
                anchors.fill: parent
                color: Tokens.outline
            }
            Rectangle {
                width: parent.width * Math.min(1, row.d.fraction)
                height: parent.height
                radius: 0.5
                color: row.d.dimBar ? Qt.alpha(Tokens.text, 0.28) : Qt.alpha(Tokens.accent, 0.8)

                Behavior on width {
                    NumberAnimation {
                        duration: Tokens.baseMs
                        easing.type: Tokens.easeMove
                    }
                }
            }
        }

        // The one under the cursor: the ruler
        Loader {
            active: row.ruled
            x: row.textX
            y: row.baseH - 6 - 20
            width: row.width - row.textX - 16
            height: 20

            sourceComponent: ProgressRule {
                value: row.d.fraction
                lens: 11
                reading: row.d.breathing && row.st !== "checking" ? "" : Math.floor(row.d.fraction * 100) + "%"
                lit: row.d.dimBar ? Qt.alpha(Tokens.text, 0.35) : Qt.alpha(Tokens.accent, 0.85)
                markColor: row.d.dimBar ? Qt.alpha(Tokens.text, 0.5) : Tokens.accent
            }
        }

        // Speed or size, when the actions are away
        Column {
            opacity: row.showActions ? 0 : 1
            visible: opacity > 0.01
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: (row.topH - height) / 2
            spacing: 2

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }

            Label {
                anchors.right: parent.right
                text: row.d.top
                color: row.st === "failed" ? Tokens.critical : (row.st === "downloading" ? Tokens.text : Tokens.dim)
                font.pixelSize: Tokens.fsBody
                font.bold: row.st === "downloading"
            }
            Label {
                anchors.right: parent.right
                text: row.d.bottom
                color: Tokens.dim
                font.pixelSize: Tokens.fsChip
            }
        }

        // The actions: under the pointer or the cursor
        Row {
            opacity: row.showActions ? 1 : 0
            visible: opacity > 0.01
            anchors.right: parent.right
            anchors.rightMargin: 10
            y: (row.topH - height) / 2
            spacing: 2

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }

            HoverHandler {
                id: actionsHover
            }

            IconButton {
                visible: row.d.pausable || row.d.paused
                size: 26
                glyph: row.d.pausable ? Icons.pause : Icons.play
                tip: row.d.pausable ? "Pause" : "Resume"
                onClicked: row.pauseClicked()
                onHoveredChanged: row.tipped(hovered ? tip : "")
            }
            IconButton {
                visible: row.d.failed
                size: 26
                glyph: Icons.refresh
                tip: "Retry"
                onClicked: row.retryClicked()
                onHoveredChanged: row.tipped(hovered ? tip : "")
            }
            IconButton {
                visible: row.d.relinkable
                size: 26
                glyph: Icons.link
                tip: "New link: keeps the partial file"
                onClicked: row.relinkClicked()
                onHoveredChanged: row.tipped(hovered ? tip : "")
            }
            IconButton {
                visible: row.d.openable
                size: 26
                glyph: Icons.openExternal
                tip: "Open"
                onClicked: row.openClicked()
                onHoveredChanged: row.tipped(hovered ? tip : "")
            }
            IconButton {
                visible: row.d.hasPath
                size: 26
                glyph: Icons.folderOpen
                tip: "Show in the file manager"
                onClicked: row.folderClicked()
                onHoveredChanged: row.tipped(hovered ? tip : "")
            }
            IconButton {
                visible: row.d.hasLink
                size: 26
                glyph: Icons.copy
                tip: row.d.copyTip
                onClicked: row.copyClicked()
                onHoveredChanged: row.tipped(hovered ? tip : "")
            }
            IconButton {
                size: 26
                glyph: Icons.close
                danger: true
                tip: row.d.removeTip
                onClicked: row.removeClicked()
                onHoveredChanged: row.tipped(hovered ? tip : "")
            }
        }

        // The details
        Loader {
            active: row.expanded
            x: row.textX
            y: row.baseH
            width: row.width - row.textX - 14
            height: row.detailsH
            opacity: row.expanded ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.baseMs
                }
            }

            sourceComponent: Column {
                id: infoCol

                Repeater {
                    model: row.d.info

                    Item {
                        required property var modelData

                        width: infoCol.width
                        height: 18

                        Label {
                            width: 74
                            text: modelData[0]
                            color: Tokens.dim
                            font.pixelSize: Tokens.fsChip
                        }
                        Label {
                            x: 80
                            width: parent.width - 80
                            text: String(modelData[1])
                            opacity: 0.85
                            font.pixelSize: Tokens.fsChip
                            elide: Text.ElideMiddle
                        }
                    }
                }
            }
        }
    }
}

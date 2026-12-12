// One monitor's strip of workspace discs with its sliding highlight (the glider).
// Workspaces.qml makes one per monitor and reads the glider's position from here
// to place the ruler marker. The pills tell the glider where they are.
import QtQuick
import qs.core
import qs.components
import qs.services

Item {
    id: group

    required property string modelData
    property string targetMonitor: ""
    property bool compactOthers: false

    signal wheeled(real dy)

    readonly property bool isLocal: modelData === targetMonitor
    readonly property bool folded: !isLocal && compactOthers
    readonly property var info: Spaces.summary[modelData] ?? ({
            shown: 0,
            rest: 0,
            urgent: false
        })
    // Height of a disc here; the glider is the same
    readonly property real pillH: isLocal ? Tokens.chip : Tokens.chip - 4
    // Room between the group's ends and its first / last disc
    readonly property int pad: Tokens.spaceMd

    // ---- The glider's state ---------------------------------------
    // The active pill writes these three (it has Bindings aimed at
    // this group). markX is its left edge in this group's row.
    property real markX: 0
    property real markW: 0
    property bool markFocused: false
    // Where the glider's two edges are, easing towards the mark
    property real edgeL: 0
    property real edgeR: 0
    // Which way it last moved: the leading edge is the quick one
    property bool goingRight: true
    // Off for the first moments, so the glider appears in place
    // instead of sliding in from the left when the bar starts
    property bool settled: false

    function followMark() {
        // The pill has no width yet: nothing to follow
        if (markW < 1)
            return;
        const left = markX;
        const right = markX + markW;
        const move = (left + right) - (edgeL + edgeR);
        // Ignore the small drifts of a pill that is only resizing
        if (Math.abs(move) > 6)
            goingRight = move > 0;
        edgeL = left;
        edgeR = right;
    }

    onMarkXChanged: followMark()
    onMarkWChanged: followMark()

    Behavior on edgeL {
        enabled: group.settled

        NumberAnimation {
            duration: group.goingRight ? Tokens.moveMs : Tokens.fadeMs
            easing.type: Tokens.easeMove
        }
    }

    Behavior on edgeR {
        enabled: group.settled

        NumberAnimation {
            duration: group.goingRight ? Tokens.fadeMs : Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    Timer {
        interval: 600
        running: true
        onTriggered: group.settled = true
    }

    visible: info.shown > 0
    implicitHeight: Tokens.barH
    implicitWidth: pills.implicitWidth + pad * 2

    // ---- The glider ---------------------------------------------------
    // Declared before the pills, so it sits behind their icons.
    Rectangle {
        id: glider

        visible: group.markW > 0
        x: group.edgeL
        width: Math.max(0, group.edgeR - group.edgeL)
        height: group.pillH
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        antialiasing: true
        // A soft fill, no ring or underline: the ruler's marker above already says where you are
        color: group.markFocused ? Qt.alpha(Tokens.accent, Tokens.selectedAlpha) : Tokens.hoverFill

        Behavior on color {
            ColorAnimation {
                duration: Tokens.baseMs
            }
        }

        EdgeLight {
            corner: glider.height
        }
    }

    Row {
        id: pills

        anchors.centerIn: parent
        spacing: Tokens.spaceSm

        // A pill for every possible id; each decides for itself
        // whether it belongs here (see WorkspacePill.qml)
        Repeater {
            model: Spaces.idCount

            delegate: WorkspacePill {
                required property int index

                anchors.verticalCenter: parent.verticalCenter
                wsId: index + 1
                monitorName: group.modelData
                local: group.isLocal
                compact: group.folded
                pillH: group.pillH
                tracker: group
            }
        }

        // What the fold hides
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: group.folded && group.info.rest > 0
            leftPadding: 4
            rightPadding: 4
            textFormat: Text.PlainText
            text: "+" + group.info.rest
            color: group.info.urgent ? Tokens.critical : Tokens.dim

            font {
                family: Tokens.fontFamily
                pixelSize: Tokens.fsChip
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => group.wheeled(event.angleDelta.y)
    }
}
